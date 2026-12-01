using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Threading;

// Add a local-space offset to the position curve of named bones in
// Civ VI animations. The game animations carry joint positions, so a moved
// joint needs its own copies of the animations.
//
//   ShiftAnimationBones.exe <CivNexus6.exe> <offsets.txt> <out dir> <anim.fgx...>
//
// offsets.txt: one "BoneName dx dy dz" per line. Build with the 64-bit csc and
// /unsafe, next to a copy of SampleScoutAnimation.exe.config.
internal static unsafe class ShiftAnimationBones
{
    private const BindingFlags Any = BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance;
    private const byte D3Constant32f = 4;
    // D3K16uC16u, D3K8uC8u, D3I1K32fC32f, D3I1K16uC16u, D3I1K8uC8u: all store
    // value = offset + scale * control, with the three offsets at byte 16.
    private static readonly byte[] Offset3 = { 10, 11, 16, 17, 18 };

    private static object Prop(object instance, string name)
    {
        return instance.GetType().GetProperty(name, Any).GetValue(instance, null);
    }

    [STAThread]
    private static int Main(string[] args)
    {
        if (args.Length < 4)
            throw new ArgumentException("CivNexus6.exe, offsets file, output directory and animation FGX path(s) are required.");
        Thread.CurrentThread.CurrentCulture = CultureInfo.InvariantCulture;
        string executable = Path.GetFullPath(args[0]);
        string directory = Path.GetDirectoryName(executable);
        AppDomain.CurrentDomain.AssemblyResolve += (sender, eventArgs) =>
        {
            string path = Path.Combine(directory, new AssemblyName(eventArgs.Name).Name + ".dll");
            return File.Exists(path) ? Assembly.LoadFrom(path) : null;
        };
        Dictionary<string, float[]> offsets = File.ReadAllLines(args[1])
            .Select(line => line.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries))
            .Where(parts => parts.Length == 4)
            .ToDictionary(parts => parts[0], parts => parts.Skip(1).Select(float.Parse).ToArray());
        string output = Path.GetFullPath(args[2]);
        Directory.CreateDirectory(output);
        string[] animations = args.Skip(3).Select(Path.GetFullPath).ToArray();
        Directory.SetCurrentDirectory(directory);
        Run(executable, offsets, output, animations);
        return 0;
    }

    private static void Run(string executable, Dictionary<string, float[]> offsets, string output, string[] animations)
    {
        Type formType = Assembly.LoadFrom(executable).GetType("NexusBuddy.CivNexusSixApplicationForm", true);
        using (IDisposable form = (IDisposable)Activator.CreateInstance(formType, true))
        {
            MethodInfo open = formType.GetMethod("OpenFileAsTempFileCopy");
            foreach (string path in animations)
            {
                object file = open.Invoke(form, new object[] { path, "amber-shift" });
                int shifted = 0;
                // Tracks may share curve data; shift each block once.
                var done = new Dictionary<IntPtr, float[]>();
                foreach (object animation in (IEnumerable)Prop(file, "Animations"))
                    foreach (object group in (IEnumerable)Prop(animation, "TrackGroups"))
                        foreach (object track in (IEnumerable)Prop(group, "TransformTracks"))
                        {
                            float[] offset;
                            if (!offsets.TryGetValue((string)Prop(track, "Name"), out offset))
                                continue;
                            Shift(Prop(track, "PositionCurve"), offset, path, done);
                            shifted++;
                        }
                if (shifted == 0)
                    throw new InvalidOperationException("No matching tracks in " + path);
                string target = Path.Combine(output, Path.GetFileName(path));
                File.Delete(target);
                file.GetType().GetProperty("Filename").SetValue(file, target, null);
                file.GetType().GetProperty("Source").SetValue(file, "Tool", null);
                file.GetType().GetMethod("Save", Type.EmptyTypes).Invoke(file, null);
                Console.WriteLine(Path.GetFileName(path) + ": " + shifted + " tracks");
            }
        }
    }

    // A granny_curve2 is a (type, data) variant. D3Constant32f data is a two-byte
    // header, two more bytes and the three floats; the scaled formats keep three
    // scales there and the three offsets after them.
    private static void Shift(object curve, float[] offset, string path, Dictionary<IntPtr, float[]> done)
    {
        object pointer = curve.GetType().GetField("m_pkCurve", Any).GetValue(curve);
        byte* native = (byte*)Pointer.Unbox(pointer);
        byte* data = *(byte**)(native + sizeof(void*));
        int at;
        if (data[0] == D3Constant32f)
            at = 4;
        else if (Offset3.Contains(data[0]))
            at = 16;
        else
            throw new InvalidOperationException("Unhandled position curve format " + data[0] + " in " + path);
        float[] earlier;
        if (done.TryGetValue((IntPtr)data, out earlier))
        {
            if (!earlier.SequenceEqual(offset))
                throw new InvalidOperationException("Two bones with different offsets share a curve in " + path);
            return;
        }
        done.Add((IntPtr)data, offset);
        float* value = (float*)(data + at);
        for (int i = 0; i < 3; i++)
            value[i] += offset[i];
    }
}
