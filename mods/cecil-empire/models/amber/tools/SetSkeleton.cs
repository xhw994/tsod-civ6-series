using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;

// Give a Civ VI model file the joint positions and inverse bind matrices of a
// CN6 skeleton with the same bones. CivNexus6 "overwrite" replaces meshes only.
//
//   SetSkeleton.exe <CivNexus6.exe> <model.fgx> <skeleton.cn6> <out.fgx>
//
// Build with the 64-bit csc and /unsafe, next to a copy of SampleScoutAnimation.exe.config.
internal static unsafe class SetSkeleton
{
    private const BindingFlags Any = BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance;
    // granny_bone, packed: name pointer 8, parent 4, transform flags 4, position 12,
    // orientation 16, scale/shear 36, inverse world 64, LOD error 4, extended data 16.
    private const int BoneSize = 164, PositionAt = 16, InverseAt = 80;

    [STAThread]
    private static int Main(string[] args)
    {
        if (args.Length != 4)
            throw new ArgumentException("CivNexus6.exe, model FGX, skeleton CN6 and output FGX are required.");
        Thread.CurrentThread.CurrentCulture = CultureInfo.InvariantCulture;
        string executable = Path.GetFullPath(args[0]);
        string directory = Path.GetDirectoryName(executable);
        AppDomain.CurrentDomain.AssemblyResolve += (sender, eventArgs) =>
        {
            string path = Path.Combine(directory, new AssemblyName(eventArgs.Name).Name + ".dll");
            return File.Exists(path) ? Assembly.LoadFrom(path) : null;
        };
        string model = Path.GetFullPath(args[1]), cn6 = Path.GetFullPath(args[2]), output = Path.GetFullPath(args[3]);
        Directory.SetCurrentDirectory(directory);
        Run(executable, model, cn6, output);
        return 0;
    }

    private static void Run(string executable, string model, string cn6, string output)
    {
        // name -> position (3) and inverse world (16)
        var wanted = new Dictionary<string, float[]>();
        string[] lines = File.ReadAllLines(cn6);
        for (int i = Array.IndexOf(lines, "skeleton") + 1; i < lines.Length && lines[i].Length > 0 && char.IsDigit(lines[i][0]); i++)
        {
            string name = lines[i].Split('"')[1];
            float[] numbers = lines[i].Split('"')[2].Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries)
                .Skip(1).Select(float.Parse).ToArray();
            wanted[name] = numbers.Take(3).Concat(numbers.Skip(7).Take(16)).ToArray();
        }

        Assembly tool = Assembly.LoadFrom(executable);
        Type formType = tool.GetType("NexusBuddy.CivNexusSixApplicationForm", true);
        Type wrapperType = tool.GetType("NexusBuddy.GrannyWrappers.GrannySkeletonWrapper", true);
        using (IDisposable form = (IDisposable)Activator.CreateInstance(formType, true))
        {
            object file = formType.GetMethod("OpenFileAsTempFileCopy").Invoke(form, new object[] { model, "amber-skeleton" });
            object first = ((IEnumerable)file.GetType().GetProperty("Models").GetValue(file, null)).Cast<object>().First();
            object skeleton = first.GetType().GetProperty("Skeleton", Any).GetValue(first, null);
            object wrapper = Activator.CreateInstance(wrapperType, new[] { skeleton });
            object info = wrapperType.GetMethod("readSkeletonInfo").Invoke(wrapper, null);
            var names = ((IEnumerable)info.GetType().GetField("bones").GetValue(info)).Cast<object>()
                .Select(bone => (string)bone.GetType().GetField("name").GetValue(bone)).ToList();
            var positions = ((IEnumerable)info.GetType().GetField("bones").GetValue(info)).Cast<object>()
                .Select(bone => bone.GetType().GetField("localTransform").GetValue(bone))
                .Select(local => (float[])local.GetType().GetField("position").GetValue(local)).ToList();
            IntPtr field = (IntPtr)wrapperType.GetMethod("getBonesPtr").Invoke(wrapper, null);
            byte* bones = (byte*)(long)Marshal.ReadInt64(field);
            if (names.Count != wanted.Count)
                throw new InvalidOperationException("Bone count differs: " + names.Count + " and " + wanted.Count);

            int changed = 0;
            for (int i = 0; i < names.Count; i++)
            {
                float* position = (float*)(bones + i * BoneSize + PositionAt);
                // Prove the layout before writing into it.
                for (int k = 0; k < 3; k++)
                    if (Math.Abs(position[k] - positions[i][k]) > 1e-4f)
                        throw new InvalidOperationException("Unexpected bone layout at " + names[i]);
                float[] values = wanted[names[i]];
                float* inverse = (float*)(bones + i * BoneSize + InverseAt);
                bool differs = false;
                for (int k = 0; k < 3; k++)
                {
                    differs |= Math.Abs(position[k] - values[k]) > 1e-3f;
                    position[k] = values[k];
                }
                for (int k = 0; k < 16; k++)
                {
                    differs |= Math.Abs(inverse[k] - values[3 + k]) > 1e-3f;
                    inverse[k] = values[3 + k];
                }
                if (differs)
                    changed++;
            }

            File.Delete(output);
            file.GetType().GetProperty("Filename").SetValue(file, output, null);
            file.GetType().GetProperty("Source").SetValue(file, "Tool", null);
            file.GetType().GetMethod("Save", Type.EmptyTypes).Invoke(file, null);
            Console.WriteLine("bones changed: " + changed);
        }
    }
}
