// Restore the SDK importer's model, skeleton and placement on an FGX written by "CivNexus6 overwrite",
// whose host keeps its own names and map placement. Built and run by oath_ring_civ6.py.
// Usage: oath_ring_fgx.exe <target.fgx> <importer reference.fgx>
using System;
using System.Globalization;
using System.Threading;
using NexusBuddy;
using NexusBuddy.GrannyWrappers;

class OathRingFgx {
    static string Show(float[] v) { return "[" + string.Join(" ", Array.ConvertAll(v, x => x.ToString("G6"))) + "]"; }

    [STAThread]
    static void Main(string[] args) {
        Thread.CurrentThread.CurrentCulture = CultureInfo.InvariantCulture;
        using (var form = new CivNexusSixApplicationForm()) {
            var reference = form.OpenFileAction(args[1]).Models[0];
            var source = new GrannyTransformWrapper(reference.InitialPlacement);
            int flags = source.Flags;
            var position = (float[])source.Position.Clone();
            var orientation = (float[])source.Orientation.Clone();
            var scaleShear = (float[])source.ScaleShear.Clone();
            string name = reference.Name;

            var asset = form.OpenFileAction(args[0]);
            var model = asset.Models[0];
            var placement = new GrannyTransformWrapper(model.InitialPlacement);
            placement.Position = position;
            placement.Orientation = orientation;
            placement.ScaleShear = scaleShear;
            placement.Flags = flags;
            new GrannyModelWrapper(model).setName(name);
            new GrannySkeletonWrapper(model.Skeleton).setName(name);
            foreach (var bone in model.Skeleton.Bones) new GrannyBoneWrapper(bone).setName(name);
            asset.Save();
            Console.WriteLine("{0}: placement {1} {2}, {3} meshes", name, Show(placement.Position),
                              Show(placement.Orientation), model.MeshBindings.Count);
        }
    }
}
