// Granny helper for UNIT_TSOD_GORGON_PLATFORM (adapted from Silver Star Temple's verified GDR_Root rigid pipeline).
//   rigid  <host.fgx> <target.fgx> <bone>                   Rewrite target.fgx meshes to rigid host head_back layout on <bone>
//   death  <GDR_Death.fgx> <keys.txt> <out.fgx> [clipName] Replace GDR_Root curve from keyframe file (t px py pz qx qy qz qw)
//   sample <skeleton.fgx> <out.json> <bone> <step> <clip.fgx>...
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using Firaxis.Granny;
using Firaxis.Utility;

unsafe class GorgonGranny
{
    static readonly List<object> Keep = new List<object>();

    static IGrannyFile Load(string path)
    {
        var file = Context.Get<GrannyContext>().LoadGrannyFile(path);
        Keep.Add(file);
        return file;
    }

    static byte* Field(object wrapper, string name)
    {
        var field = wrapper.GetType().GetField(name, BindingFlags.NonPublic | BindingFlags.Instance);
        return (byte*)Pointer.Unbox(field.GetValue(wrapper));
    }

    static IntPtr Floats(float[] values)
    {
        var memory = Marshal.AllocHGlobal(values.Length * sizeof(float));
        Marshal.Copy(values, 0, memory, values.Length);
        return memory;
    }

    static void SetLinearCurve(IGrannyFile file, IGrannyCurve curve, float[] knots, float[] controls)
    {
        var getType = file.GetType().GetMethod("GetStaticGrannyType", BindingFlags.NonPublic | BindingFlags.Public | BindingFlags.Instance);
        var type = (byte*)Pointer.Unbox(getType.Invoke(file, new object[] { CurveDataType.DaK32fC32fType }));
        var data = (byte*)Marshal.AllocHGlobal(28);
        data[0] = 1; data[1] = 1; *(short*)(data + 2) = 0;
        *(int*)(data + 4) = knots.Length; *(IntPtr*)(data + 8) = Floats(knots);
        *(int*)(data + 16) = controls.Length; *(IntPtr*)(data + 20) = Floats(controls);
        var slot = Field(curve, "m_pkCurve");
        *(IntPtr*)slot = (IntPtr)type;
        *(IntPtr*)(slot + 8) = (IntPtr)data;
    }

    static byte* VertexData(IGrannyMesh mesh)
    {
        var data = *(byte**)(Field(mesh, "m_pkMesh") + 8);
        if (*(int*)(data + 8) != mesh.VertexCount) throw new InvalidDataException("vertex data layout mismatch");
        return data;
    }

    static Dictionary<string, int[]> Members(byte* type, out int stride)
    {
        var members = new Dictionary<string, int[]>();
        stride = 0;
        for (var e = type; *(int*)e != 0; e += 44)
        {
            int kind = *(int*)e, width = Math.Max(1, *(int*)(e + 20));
            int unit = kind == 10 ? 4 : kind == 12 || kind == 14 ? 1 : 0;
            if (unit == 0) throw new InvalidDataException("unexpected vertex member type " + kind);
            members[Marshal.PtrToStringAnsi(*(IntPtr*)(e + 4))] = new[] { stride, unit * width };
            stride += unit * width;
        }
        return members;
    }

    static void Rigid(string hostPath, string target, string bone)
    {
        var host = Load(Path.GetFullPath(hostPath));
        var likeData = VertexData(host.Meshes.Single(m => m.Name == "head_back"));
        int after;
        var layout = Members(*(byte**)likeData, out after);
        var file = Load(Path.GetFullPath(target));
        var copies = new List<byte[]>();
        foreach (var mesh in file.Meshes)
        {
            if (mesh.BoneBindings[0] != bone) throw new InvalidDataException(mesh.Name + " is not bound to " + bone + " first");
            var data = VertexData(mesh);
            int before;
            var source = Members(*(byte**)data, out before);
            int count = *(int*)(data + 8);
            var old = *(byte**)(data + 12);
            int weights = source["BoneWeights"][0], indices = source["BoneIndices"][0], slots = source["BoneWeights"][1];
            for (int v = 0; v < count; v++)
                for (int s = 0; s < slots; s++)
                    if (old[v * before + weights + s] != (s == 0 ? 255 : 0) || s == 0 && old[v * before + indices] != 0)
                        throw new InvalidDataException(mesh.Name + " vertex " + v + " is not fully on binding 0");
            *(int*)(Field(mesh, "m_pkMesh") + 48) = 1;
            var next = (byte*)Marshal.AllocHGlobal(count * after);
            foreach (var member in layout)
            {
                int[] from;
                if (!source.TryGetValue(member.Key, out from) || from[1] != member.Value[1])
                    throw new InvalidDataException(mesh.Name + " has no " + member.Key + " of host size");
                for (int v = 0; v < count; v++)
                    Buffer.MemoryCopy(old + v * before + from[0], next + v * after + member.Value[0], member.Value[1], member.Value[1]);
            }
            var copy = new byte[count * after];
            Marshal.Copy((IntPtr)next, copy, 0, copy.Length);
            copies.Add(copy);
            *(IntPtr*)data = *(IntPtr*)likeData;
            *(byte**)(data + 12) = next;
            *(int*)(data + 20) = *(int*)(likeData + 20);
            *(IntPtr*)(data + 24) = *(IntPtr*)(likeData + 24);
        }
        if (!file.Save()) throw new IOException("Granny save failed");
        var saved = Load(Path.GetFullPath(target));
        for (int m = 0; m < saved.Meshes.Count; m++)
        {
            var data = VertexData(saved.Meshes[m]);
            int stride;
            var members = Members(*(byte**)data, out stride);
            if (stride != after || !members.Keys.SequenceEqual(layout.Keys)) throw new InvalidDataException("saved layout mismatch");
            if (saved.Meshes[m].BoneBindings.Count != 1 || saved.Meshes[m].BoneBindings[0] != bone) throw new InvalidDataException("saved binding mismatch");
            var bytes = new byte[copies[m].Length];
            Marshal.Copy((IntPtr)(*(byte**)(data + 12)), bytes, 0, bytes.Length);
            if (!bytes.SequenceEqual(copies[m])) throw new InvalidDataException("saved vertices differ");
            Console.WriteLine("{0}: {1} vertices, stride {2} [{3}], bound to {4}", saved.Meshes[m].Name,
                              saved.Meshes[m].VertexCount, stride, string.Join(" ", members.Keys), saved.Meshes[m].BoneBindings[0]);
        }
    }

    static void KeepOneTrackGroup(IGrannyFile file, IGrannyAnimation animation, string name)
    {
        byte* clip = Field(animation, "m_pkAnimation"), info = Field(file, "m_info");
        int count = *(int*)(clip + 20);
        if (count != animation.TrackGroups.Count || *(int*)(info + 108) != count) throw new InvalidDataException("track group layout mismatch");
        var groups = *(IntPtr**)(clip + 24);
        var only = (IntPtr*)Marshal.AllocHGlobal(IntPtr.Size);
        *only = groups[animation.TrackGroups.FindIndex(g => g.Name == name)];
        foreach (var slot in new[] { clip + 20, info + 108 })
        {
            *(int*)slot = 1;
            *(IntPtr**)(slot + 4) = only;
        }
    }

    static void Death(string source, string keysPath, string target, string clipName)
    {
        var keys = File.ReadAllLines(keysPath).Where(l => l.Trim().Length > 0)
            .Select(l => l.Split(' ').Select(v => float.Parse(v, CultureInfo.InvariantCulture)).ToArray()).ToArray();
        File.Copy(source, target, true);
        var file = Load(Path.GetFullPath(target));
        var animation = file.Animations.Single();
        var group = animation.TrackGroups.Single(g => g.Name == "Root");
        var track = group.TransformTracks.Single(t => t.Name == "GDR_Root");
        if (keys.Last()[0] > animation.Duration + 1e-3f) throw new InvalidDataException("keys outlast the clip");
        var knots = keys.Select(k => k[0]).ToArray();
        SetLinearCurve(file, track.PositionCurve, knots, keys.SelectMany(k => k.Skip(1).Take(3)).ToArray());
        SetLinearCurve(file, track.OrientationCurve, knots, keys.SelectMany(k => k.Skip(4).Take(4)).ToArray());
        animation.Name = clipName;
        KeepOneTrackGroup(file, animation, "Root");
        if (!file.Save()) throw new IOException("Granny save failed");
        Console.WriteLine("saved {0}: {1} keys, clip {2:0.###} s, name={3}", target, keys.Length, animation.Duration, clipName);
    }

    static double[] Multiply(float[] a, float[] b)
    {
        var r = new double[16];
        for (int i = 0; i < 4; i++)
            for (int j = 0; j < 4; j++)
                for (int k = 0; k < 4; k++)
                    r[i * 4 + j] += (double)a[i * 4 + k] * b[k * 4 + j];
        return r;
    }

    static void Sample(string skeletonPath, string output, string boneName, float step, string[] clips)
    {
        var model = Load(Path.GetFullPath(skeletonPath)).Models.Single();
        var bones = model.Skeleton.Bones;
        int index = Enumerable.Range(0, bones.Count).Single(i => bones[i].Name == boneName);
        var json = new StringBuilder("{\"bone\": \"" + boneName + "\", \"index\": " + index + ", \"clips\": {");
        for (int c = 0; c < clips.Length; c++)
        {
            var animation = Load(Path.GetFullPath(clips[c])).Animations.Single();
            var frames = new List<string>();
            int count = (int)Math.Round(animation.Duration / step) + 1;
            for (int f = 0; f < count; f++)
            {
                float time = Math.Min(animation.Duration, f * step);
                var skin = Multiply(bones[index].InverseWorldTransform, animation.SampleBone(model, boneName, time));
                frames.Add("[" + time.ToString("0.####") + "," + string.Join(",", skin.Select(v => v.ToString("0.######"))) + "]");
            }
            json.Append((c == 0 ? "" : ",") + "\n\"" + Path.GetFileNameWithoutExtension(clips[c]) + "\": {\"duration\": "
                        + animation.Duration.ToString("0.####") + ", \"frames\": [" + string.Join(",", frames) + "]}");
        }
        json.Append("}}\n");
        File.WriteAllText(output, json.ToString());
        Console.WriteLine("sampled {0} (#{1}) over {2} clips", boneName, index, clips.Length);
    }

    [STAThread]
    static int Main(string[] args)
    {
        System.Threading.Thread.CurrentThread.CurrentCulture = CultureInfo.InvariantCulture;
        Context.Add(new GrannyContext());
        Context.Add(new Firaxis.IO.VirtualSpace());
        if (args.Length == 4 && args[0] == "rigid") Rigid(args[1], args[2], args[3]);
        else if ((args.Length == 4 || args.Length == 5) && args[0] == "death")
            Death(args[1], args[2], args[3], args.Length == 5 ? args[4] : "TSOD_GorgonPlatform_Death");
        else if (args.Length >= 6 && args[0] == "sample")
            Sample(args[1], args[2], args[3], float.Parse(args[4], CultureInfo.InvariantCulture), args.Skip(5).ToArray());
        else { Console.Error.WriteLine("invalid arguments"); return 2; }
        GC.KeepAlive(Keep);
        return 0;
    }
}
