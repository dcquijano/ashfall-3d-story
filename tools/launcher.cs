using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

[assembly: AssemblyTitle("Ashfall 3D")]
[assembly: AssemblyDescription("Ashfall — 3D Dark-Fantasy Story ARPG")]
[assembly: AssemblyCompany("DCQuijano Studios")]
[assembly: AssemblyProduct("Ashfall 3D: Dark-Fantasy Story Edition")]
[assembly: AssemblyCopyright("Copyright (c) 2026 DCQuijano Studios")]
[assembly: AssemblyVersion("1.5.0.0")]
[assembly: AssemblyFileVersion("1.5.0.0")]

static class AshfallLauncher
{
    static string FindGodot(string appDir)
    {
        // 1. Check alongside Ashfall.exe first
        try
        {
            foreach (var f in Directory.GetFiles(appDir, "Godot*_win64.exe"))
            {
                if (!f.EndsWith("_console.exe", StringComparison.OrdinalIgnoreCase))
                    return f;
            }
        }
        catch { }

        // 2. Check WinGet Packages (standard Godot 4 install location)
        string localApp = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
        string wingetDir = Path.Combine(localApp, "Microsoft", "WinGet", "Packages");
        if (Directory.Exists(wingetDir))
        {
            try
            {
                foreach (var f in Directory.GetFiles(wingetDir, "Godot*_win64.exe", SearchOption.AllDirectories))
                {
                    if (!f.EndsWith("_console.exe", StringComparison.OrdinalIgnoreCase))
                        return f;
                }
            }
            catch { }
        }

        // 3. Check Program Files & PATH
        string[] probeDirs = {
            Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles),
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "Godot"),
            Path.Combine(localApp, "Programs", "Godot"),
        };
        foreach (var d in probeDirs)
        {
            if (!Directory.Exists(d)) continue;
            try
            {
                foreach (var f in Directory.GetFiles(d, "Godot*.exe"))
                {
                    if (!f.EndsWith("_console.exe", StringComparison.OrdinalIgnoreCase))
                        return f;
                }
            }
            catch { }
        }

        string pathEnv = Environment.GetEnvironmentVariable("PATH") ?? "";
        foreach (var p in pathEnv.Split(';'))
        {
            if (string.IsNullOrWhiteSpace(p)) continue;
            string cand = Path.Combine(p.Trim(), "godot.exe");
            if (File.Exists(cand)) return cand;
            cand = Path.Combine(p.Trim(), "godot4.exe");
            if (File.Exists(cand)) return cand;
        }
        return null;
    }

    [STAThread]
    static void Main(string[] args)
    {
        string appDir = AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\', '/');
        string godot = FindGodot(appDir);
        if (string.IsNullOrEmpty(godot))
        {
            MessageBox.Show(
                "Godot 4 runtime was not found on this PC.\n\nInstall Godot 4 with:\n  winget install GodotEngine.GodotEngine\n\nThen launch Ashfall.exe again.",
                "Ashfall 3D — DCQuijano Studios",
                MessageBoxButtons.OK,
                MessageBoxIcon.Information
            );
            return;
        }

        // Ensure Godot's global class & asset import cache exists so fresh installs NEVER boot to a black screen!
        string cacheFile = Path.Combine(appDir, ".godot", "global_script_class_cache.cfg");
        if (!File.Exists(cacheFile))
        {
            try
            {
                var imp = new ProcessStartInfo
                {
                    FileName = godot,
                    Arguments = "--headless --path \"" + appDir + "\" --import --quit",
                    WorkingDirectory = appDir,
                    UseShellExecute = false,
                    CreateNoWindow = true,
                    WindowStyle = ProcessWindowStyle.Hidden
                };
                using (var pImp = Process.Start(imp))
                {
                    if (pImp != null) pImp.WaitForExit(35000);
                }
            }
            catch { }
        }

        var psi = new ProcessStartInfo
        {
            FileName = godot,
            Arguments = "--path \"" + appDir + "\"" + (args.Length > 0 ? " " + string.Join(" ", args) : ""),
            WorkingDirectory = appDir,
            UseShellExecute = false
        };
        Process.Start(psi);
    }
}
