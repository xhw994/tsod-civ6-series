// Granny helper for the Star Temple. Built by star_temple_game_pack.py against the CivNexus6 DLLs.
//   uv     <host.fgx> <mesh.fgx>                       give mesh.fgx the host vertex layout with UV2 = UV3 = UV1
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

    // CivNexus6 writes UV1 only; the GDR vertex layout carries three float3 channels.
    // granny_mesh is {name*, vertex data*, ...}; granny_vertex_data is
    // {type*, i32 count, u8* vertices, i32 nameCount, char** names, ...}, packed to 4 bytes.
    static void CopyUv(string hostPath, string target)
    {
        var host = Load(Path.GetFullPath(hostPath));
        var like = host.Meshes.Single(m => m.Name == "GDR_body");
        var likeData = *(byte**)(Field(like, "m_pkMesh") + 8);
        var file = Load(Path.GetFullPath(target));
        foreach (var mesh in file.Meshes)
        {
            var data = *(byte**)(Field(mesh, "m_pkMesh") + 8);
            int count = *(int*)(data + 8);
            if (count != mesh.VertexCount) throw new InvalidDataException("vertex data layout");
            // position 12, weights 8, indices 8, normal 12, tangent 12, binormal 12, uv 12
            const int Before = 76, After = 100, Uv = 64;
            var old = *(byte**)(data + 12);
            var next = (byte*)Marshal.AllocHGlobal(count * After);
            for (int v = 0; v < count; v++)
            {
                byte* from = old + v * Before, to = next + v * After;
                Buffer.MemoryCopy(from, to, Before, Before);
                Buffer.MemoryCopy(from + Uv, to + Before, 12, 12);
                Buffer.MemoryCopy(from + Uv, to + Before + 12, 12, 12);
            }
            *(IntPtr*)data = *(IntPtr*)likeData;
            *(byte**)(data + 12) = next;
            *(int*)(data + 20) = *(int*)(likeData + 20);
            *(IntPtr*)(data + 24) = *(IntPtr*)(likeData + 24);
        }
        if (!file.Save()) throw new IOException("Granny save failed");
        Console.WriteLine("UV channels copied on {0} meshes", file.Meshes.Count);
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
        if (args.Length == 3 && args[0] == "uv") CopyUv(args[1], args[2]);
        else if (args.Length == 4 && args[0] == "death") Death(args[1], args[2], args[3]);
        else if (args.Length >= 6 && args[0] == "sample")
            Sample(args[1], args[2], args[3], float.Parse(args[4], CultureInfo.InvariantCulture), args.Skip(5).ToArray());
        else { Console.Error.WriteLine("usage: see the header of star_temple_granny.cs"); return 2; }
        GC.KeepAlive(Keep);
        return 0;
    }
}
