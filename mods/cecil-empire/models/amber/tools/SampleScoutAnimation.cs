using System;
using System.Collections;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Threading;

// Invoke the existing CivNexus6 sampler without installing a Blender add-on.
internal static class SampleScoutAnimation
{
    [STAThread]
    private static int Main(string[] args)
    {
        if (args.Length < 3)
            throw new ArgumentException("CivNexus6.exe, Scout_Root.fgx, and animation FGX path(s) are required.");
        Thread.CurrentThread.CurrentCulture = CultureInfo.InvariantCulture;
        string executable = Path.GetFullPath(args[0]);
        string directory = Path.GetDirectoryName(executable);
        AppDomain.CurrentDomain.AssemblyResolve += (sender, eventArgs) =>
        {
            string path = Path.Combine(directory, new AssemblyName(eventArgs.Name).Name + ".dll");
            return File.Exists(path) ? Assembly.LoadFrom(path) : null;
        };
        Directory.SetCurrentDirectory(directory);
        Assembly tool = Assembly.LoadFrom(executable);
        Type formType = tool.GetType("NexusBuddy.CivNexusSixApplicationForm", true);
        Type sampler = tool.GetType("NexusBuddy.FileOps.NB2NA2FileOps", true);
        using (IDisposable form = (IDisposable)Activator.CreateInstance(formType, true))
        {
            MethodInfo open = formType.GetMethod("OpenFileAsTempFileCopy");
            object host = open.Invoke(form, new object[] { args[1], "amber-host" });
            object model = First(host, "Models");
            for (int i = 2; i < args.Length; i++)
            {
                string path = Path.GetFullPath(args[i]);
                object file = open.Invoke(form, new object[] { path, "amber-animation" });
                object animation = First(file, "Animations");
                int retries = (int)sampler.GetMethod("exportNA2").Invoke(null,
                    new object[] { model, animation, path, -1f, -1f, 30, 3 });
                if (retries >= 3)
                    throw new InvalidOperationException("Failed to sample " + path);
                Console.WriteLine(Path.GetFileName(path));
            }
        }
        return 0;
    }

    private static object First(object instance, string property)
    {
        PropertyInfo entry = instance.GetType().GetProperty(property);
        IEnumerator items = ((IEnumerable)entry.GetValue(instance, null)).GetEnumerator();
        if (!items.MoveNext())
            throw new InvalidOperationException("No " + property + " in asset.");
        return items.Current;
    }
}
