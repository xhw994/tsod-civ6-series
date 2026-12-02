// Granny helper for the Star Temple. Built by star_temple_game_pack.py against the CivNexus6 DLLs.
//   rigid  <host.fgx> <mesh.fgx> <bone>                make mesh.fgx rigid on <bone> in the layout of the host's head_back
//   death  <GDR_Death.fgx> <keys.txt> <out.fgx>        replace the GDR_Root curves with the keys (t px py pz qx qy qz qw)
//   sample <skeleton.fgx> <out.json> <bone> <step> <clip.fgx>...   bone skin matrices (inverse bind * world) over time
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

unsafe class StarTempleGranny
{
    static readonly List<object> Keep = new List<object>();

    static IGrannyFile Load(string path)
    {
        var file = Context.Get<GrannyContext>().LoadGrannyFile(path);
        Keep.Add(file); // a collected file frees the native data under live wrappers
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

    // granny_curve2 is {type definition*, object*}; DaK32fC32f is
    // {u8 format, u8 degree, i16 pad, i32 knotCount, float* knots, i32 controlCount, float* controls}.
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

    // granny_mesh is {name*, vertex data*, ...}; granny_vertex_data is
    // {type*, i32 count, u8* vertices, i32 nameCount, char** names, ...}, packed to 4 bytes.
    static byte* VertexData(IGrannyMesh mesh)
    {
        var data = *(byte**)(Field(mesh, "m_pkMesh") + 8);
        if (*(int*)(data + 8) != mesh.VertexCount) throw new InvalidDataException("vertex data layout");
        return data;
    }

    // Member name -> (byte offset, byte size) of a granny_data_type_definition array, 64-bit and packed to 4:
    // {i32 type, char* name, type* reference, i32 arrayWidth, i32 extra[3], u64 ignored}.
    // Member types used here: 10 Real32, 12 UInt8, 14 NormalUInt8.
    static Dictionary<string, int[]> Members(byte* type, out int stride)
    {
        var members = new Dictionary<string, int[]>();
        stride = 0;
        for (var e = type; *(int*)e != 0; e += 44)
        {
            int kind = *(int*)e, width = Math.Max(1, *(int*)(e + 20));
            int unit = kind == 10 ? 4 : kind == 12 || kind == 14 ? 1 : 0;
            if (unit == 0) throw new InvalidDataException("vertex member type " + kind);
            members[Marshal.PtrToStringAnsi(*(IntPtr*)(e + 4))] = new[] { stride, unit * width };
            stride += unit * width;
        }
        return members;
    }

    // The game only has render pipelines for the vertex layouts that official units ship. The temple is one
    // rigid body on one bone, so it takes the layout of the GDR's rigid mesh head_back (position, normal,
    // tangent, binormal, UV1; no bone weights, one bone binding), which the official GDR material draws.
    // A mesh without bone weights follows its first bone binding, so the binding to GDR_Root carries the
    // animation as the full weight on it did.
    // Pitfall: the GDR body layout (weights plus three UV sets) on a one-bone mesh has no pipeline and the
    // unit draws nothing or a flat fallback ("Unable to locate appropriate Pipeline State Object").
    // granny_mesh: bone binding count at byte 48, after name, vertex data, morph targets, topology, materials.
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
            // Slot 0 carries the full weight on binding 0; the empty slots may point anywhere.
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
                    throw new InvalidDataException(mesh.Name + " has no " + member.Key + " of the host size");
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
        // Read the saved file back: same layout as head_back, same bytes as written.
        var saved = Load(Path.GetFullPath(target));
        for (int m = 0; m < saved.Meshes.Count; m++)
        {
            var data = VertexData(saved.Meshes[m]);
            int stride;
            var members = Members(*(byte**)data, out stride);
            if (stride != after || !members.Keys.SequenceEqual(layout.Keys)) throw new InvalidDataException("saved layout");
            if (saved.Meshes[m].BoneBindings.Count != 1 || saved.Meshes[m].BoneBindings[0] != bone) throw new InvalidDataException("saved binding");
            var bytes = new byte[copies[m].Length];
            Marshal.Copy((IntPtr)(*(byte**)(data + 12)), bytes, 0, bytes.Length);
            if (!bytes.SequenceEqual(copies[m])) throw new InvalidDataException("saved vertices differ");
            Console.WriteLine("{0}: {1} vertices, stride {2} [{3}], bound to {4}", saved.Meshes[m].Name,
                              saved.Meshes[m].VertexCount, stride, string.Join(" ", members.Keys), saved.Meshes[m].BoneBindings[0]);
        }
    }

    // A unit clip should carry only the track group of its model. Arrays are {i32 count, item**}:
    // granny_animation.TrackGroups at 20, granny_file_info.TrackGroups at 108.
    static void KeepOneTrackGroup(IGrannyFile file, IGrannyAnimation animation, string name)
    {
        byte* clip = Field(animation, "m_pkAnimation"), info = Field(file, "m_info");
        int count = *(int*)(clip + 20);
        if (count != animation.TrackGroups.Count || *(int*)(info + 108) != count) throw new InvalidDataException("track group layout");
        var groups = *(IntPtr**)(clip + 24);
        var only = (IntPtr*)Marshal.AllocHGlobal(IntPtr.Size);
        *only = groups[animation.TrackGroups.FindIndex(g => g.Name == name)];
        foreach (var slot in new[] { clip + 20, info + 108 })
        {
            *(int*)slot = 1;
            *(IntPtr**)(slot + 4) = only;
        }
    }

    static void Death(string source, string keysPath, string target)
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
        animation.Name = "TSOD_StarTemple_Death";
        KeepOneTrackGroup(file, animation, "Root");
        if (!file.Save()) throw new IOException("Granny save failed");
        Console.WriteLine("saved {0}: {1} keys, clip {2:0.###} s", target, keys.Length, animation.Duration);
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
        else if (args.Length == 4 && args[0] == "death") Death(args[1], args[2], args[3]);
        else if (args.Length >= 6 && args[0] == "sample")
            Sample(args[1], args[2], args[3], float.Parse(args[4], CultureInfo.InvariantCulture), args.Skip(5).ToArray());
        else { Console.Error.WriteLine("usage: see the header of star_temple_granny.cs"); return 2; }
        GC.KeepAlive(Keep);
        return 0;
    }
}
