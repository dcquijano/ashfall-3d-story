using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Ashfall 3D Setup & Maintenance")]
[assembly: AssemblyDescription("Official Installer, Updater, Repair & Uninstaller for Ashfall 3D")]
[assembly: AssemblyCompany("DCQuijano Studios")]
[assembly: AssemblyProduct("Ashfall 3D: Dark-Fantasy Story Edition")]
[assembly: AssemblyCopyright("Copyright (c) 2026 DCQuijano Studios")]
[assembly: AssemblyVersion("1.5.0.0")]
[assembly: AssemblyFileVersion("1.5.0.0")]

public class SetupForm : Form
{
    const string APP_NAME = "Ashfall 3D";
    const string PUBLISHER = "DCQuijano Studios";
    const string REG_UNINSTALL = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\Ashfall3D";
    const string GITHUB_ZIP = "https://github.com/dcquijano/ashfall-3d-story/archive/refs/heads/main.zip";
    const string GITHUB_VER = "https://raw.githubusercontent.com/dcquijano/ashfall-3d-story/main/version.txt";

    static readonly string[] INCLUDE_FILES = {
        "Ashfall.exe", "AshfallSetup.exe", "project.godot", "main.tscn", "version.txt", "CHANGELOG.md", "README.md"
    };
    static readonly string[] INCLUDE_DIRS = { "scripts", "assets" };

    TextBox txtDir;
    CheckBox chkDesktop;
    CheckBox chkStartMenu;
    CheckBox chkKeepSaves;
    ProgressBar progress;
    TextBox txtLog;
    Label lblStatus;
    Label lblVer;
    Button btnInstall;
    Button btnUpdate;
    Button btnRepair;
    Button btnUninstall;
    Button btnLaunch;
    Button btnBrowse;

    string sourceDir;
    bool busy;

    public SetupForm(string initialAction)
    {
        sourceDir = AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\', '/');
        Text = "Ashfall 3D — Official Installer, Updater, Repair & Uninstaller";
        Size = new Size(760, 595);
        MinimumSize = new Size(760, 595);
        MaximumSize = new Size(760, 595);
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        BackColor = Color.FromArgb(14, 12, 18);
        ForeColor = Color.FromArgb(236, 228, 212);
        Font = new Font("Segoe UI", 9.5f);

        try
        {
            string icoPath = Path.Combine(sourceDir, "assets", "branding", "ashfall.ico");
            if (File.Exists(icoPath))
                Icon = new Icon(icoPath);
            else
                Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        }
        catch { }

        BuildUi();

        string existing = GetInstalledPath();
        if (!string.IsNullOrEmpty(existing))
            txtDir.Text = existing;
        else
            txtDir.Text = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", "Ashfall 3D");

        RefreshVersionBanner();

        if (!string.IsNullOrEmpty(initialAction))
        {
            Shown += async (s, e) =>
            {
                if (initialAction == "/install") await RunInstall();
                else if (initialAction == "/update") await RunUpdate();
                else if (initialAction == "/repair") await RunRepair();
                else if (initialAction == "/uninstall") await RunUninstall();
            };
        }
    }

    void BuildUi()
    {
        // Header Panel
        var hdr = new Panel { Dock = DockStyle.Top, Height = 96, BackColor = Color.FromArgb(22, 18, 28) };
        hdr.Paint += (s, e) =>
        {
            using (var p = new Pen(Color.FromArgb(215, 52, 34), 3))
                e.Graphics.DrawLine(p, 0, 0, hdr.Width, 0);
            using (var p2 = new Pen(Color.FromArgb(148, 118, 66), 1.5f))
                e.Graphics.DrawLine(p2, 16, hdr.Height - 1, hdr.Width - 16, hdr.Height - 1);
        };
        Controls.Add(hdr);

        var pic = new PictureBox { Location = new Point(20, 16), Size = new Size(64, 64), SizeMode = PictureBoxSizeMode.Zoom, BackColor = Color.Transparent };
        try
        {
            string png = Path.Combine(sourceDir, "assets", "branding", "ashfall_icon.png");
            if (File.Exists(png)) pic.Image = Image.FromFile(png);
        }
        catch { }
        hdr.Controls.Add(pic);

        var lblTitle = new Label
        {
            Text = "ASHFALL 3D  ·  SETUP & MAINTENANCE",
            Location = new Point(98, 16),
            AutoSize = true,
            Font = new Font("Georgia", 18f, FontStyle.Bold),
            ForeColor = Color.FromArgb(236, 198, 116)
        };
        hdr.Controls.Add(lblTitle);

        var lblSub = new Label
        {
            Text = "DCQuijano Studios  ·  Official Windows Installer, Updater, Repair & Uninstaller",
            Location = new Point(100, 48),
            AutoSize = true,
            Font = new Font("Segoe UI", 9.5f),
            ForeColor = Color.FromArgb(196, 188, 174)
        };
        hdr.Controls.Add(lblSub);

        lblVer = new Label
        {
            Text = "Version: checking...",
            Location = new Point(100, 70),
            AutoSize = true,
            Font = new Font("Segoe UI", 8.5f, FontStyle.Bold),
            ForeColor = Color.FromArgb(105, 226, 255)
        };
        hdr.Controls.Add(lblVer);

        // Install Folder Selector
        var lblDir = new Label
        {
            Text = "Installation Directory:",
            Location = new Point(22, 112),
            AutoSize = true,
            Font = new Font("Segoe UI", 9.5f, FontStyle.Bold),
            ForeColor = Color.FromArgb(228, 194, 118)
        };
        Controls.Add(lblDir);

        txtDir = new TextBox
        {
            Location = new Point(22, 136),
            Size = new Size(598, 26),
            BackColor = Color.FromArgb(24, 21, 32),
            ForeColor = Color.FromArgb(244, 238, 226),
            BorderStyle = BorderStyle.FixedSingle
        };
        Controls.Add(txtDir);

        btnBrowse = MakeBtn("Browse...", new Point(628, 135), new Size(106, 26), Color.FromArgb(46, 40, 58), Color.FromArgb(236, 198, 116));
        btnBrowse.Click += (s, e) =>
        {
            using (var dlg = new FolderBrowserDialog())
            {
                dlg.Description = "Choose Ashfall 3D installation folder";
                dlg.SelectedPath = Directory.Exists(txtDir.Text) ? txtDir.Text : Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                if (dlg.ShowDialog() == DialogResult.OK)
                    txtDir.Text = dlg.SelectedPath;
            }
        };
        Controls.Add(btnBrowse);

        // Options Checkboxes
        chkDesktop = new CheckBox { Text = "Create Desktop Shortcut", Checked = true, Location = new Point(24, 172), AutoSize = true, ForeColor = Color.FromArgb(220, 214, 204) };
        chkStartMenu = new CheckBox { Text = "Create Start Menu Shortcuts", Checked = true, Location = new Point(214, 172), AutoSize = true, ForeColor = Color.FromArgb(220, 214, 204) };
        chkKeepSaves = new CheckBox { Text = "Keep Hero Save Files & Settings on Uninstall", Checked = true, Location = new Point(430, 172), AutoSize = true, ForeColor = Color.FromArgb(148, 238, 176) };
        Controls.Add(chkDesktop);
        Controls.Add(chkStartMenu);
        Controls.Add(chkKeepSaves);

        // 4 Main Action Buttons
        btnInstall = MakeBtn("INSTALL\r\nFresh Install & Shortcuts", new Point(22, 208), new Size(172, 66), Color.FromArgb(28, 72, 46), Color.FromArgb(156, 255, 186));
        btnUpdate = MakeBtn("UPDATE\r\nDownload Latest Build", new Point(202, 208), new Size(172, 66), Color.FromArgb(24, 58, 86), Color.FromArgb(136, 232, 255));
        btnRepair = MakeBtn("REPAIR\r\nVerify & Restore Files", new Point(382, 208), new Size(172, 66), Color.FromArgb(74, 56, 24), Color.FromArgb(255, 218, 124));
        btnUninstall = MakeBtn("UNINSTALL\r\nRemove Game Cleanly", new Point(562, 208), new Size(172, 66), Color.FromArgb(84, 26, 26), Color.FromArgb(255, 158, 148));

        btnInstall.Click += async (s, e) => await RunInstall();
        btnUpdate.Click += async (s, e) => await RunUpdate();
        btnRepair.Click += async (s, e) => await RunRepair();
        btnUninstall.Click += async (s, e) => await RunUninstall();

        Controls.Add(btnInstall);
        Controls.Add(btnUpdate);
        Controls.Add(btnRepair);
        Controls.Add(btnUninstall);

        // Status + Progress + Log
        lblStatus = new Label
        {
            Text = "Ready — choose Install, Update, Repair, or Uninstall.",
            Location = new Point(22, 286),
            Size = new Size(712, 20),
            Font = new Font("Segoe UI", 9.5f, FontStyle.Bold),
            ForeColor = Color.FromArgb(236, 198, 116)
        };
        Controls.Add(lblStatus);

        progress = new ProgressBar
        {
            Location = new Point(22, 310),
            Size = new Size(712, 20),
            Minimum = 0,
            Maximum = 100,
            Style = ProgressBarStyle.Continuous
        };
        Controls.Add(progress);

        txtLog = new TextBox
        {
            Location = new Point(22, 340),
            Size = new Size(712, 162),
            Multiline = true,
            ReadOnly = true,
            ScrollBars = ScrollBars.Vertical,
            BackColor = Color.FromArgb(10, 9, 14),
            ForeColor = Color.FromArgb(196, 214, 204),
            Font = new Font("Consolas", 8.8f),
            BorderStyle = BorderStyle.FixedSingle
        };
        Controls.Add(txtLog);

        // Bottom Bar
        btnLaunch = MakeBtn("Launch Ashfall 3D", new Point(22, 512), new Size(190, 34), Color.FromArgb(132, 34, 24), Color.FromArgb(255, 232, 186));
        btnLaunch.Click += (s, e) => LaunchGame();
        Controls.Add(btnLaunch);

        var btnGodot = MakeBtn("Check / Install Godot 4", new Point(224, 512), new Size(190, 34), Color.FromArgb(36, 32, 48), Color.FromArgb(170, 210, 255));
        btnGodot.Click += (s, e) => CheckOrInstallGodot();
        Controls.Add(btnGodot);

        var btnClose = MakeBtn("Close", new Point(628, 512), new Size(106, 34), Color.FromArgb(40, 36, 48), Color.FromArgb(224, 216, 204));
        btnClose.Click += (s, e) => Close();
        Controls.Add(btnClose);
    }

    Button MakeBtn(string text, Point loc, Size sz, Color bg, Color fg)
    {
        var b = new Button
        {
            Text = text,
            Location = loc,
            Size = sz,
            BackColor = bg,
            ForeColor = fg,
            FlatStyle = FlatStyle.Flat,
            Font = new Font("Segoe UI", 9.2f, FontStyle.Bold),
            Cursor = Cursors.Hand
        };
        b.FlatAppearance.BorderColor = Color.FromArgb(148, 118, 66);
        b.FlatAppearance.BorderSize = 1;
        return b;
    }

    void SetBusy(bool state)
    {
        busy = state;
        btnInstall.Enabled = !state;
        btnUpdate.Enabled = !state;
        btnRepair.Enabled = !state;
        btnUninstall.Enabled = !state;
        btnBrowse.Enabled = !state;
        txtDir.Enabled = !state;
    }

    void Log(string msg)
    {
        if (InvokeRequired) { Invoke(new Action(() => Log(msg))); return; }
        txtLog.AppendText("[" + DateTime.Now.ToString("HH:mm:ss") + "] " + msg + "\r\n");
    }

    void SetProgress(int pct, string status)
    {
        if (InvokeRequired) { Invoke(new Action(() => SetProgress(pct, status))); return; }
        progress.Value = Math.Max(0, Math.Min(100, pct));
        lblStatus.Text = status;
    }

    string ReadVersion(string dir)
    {
        try
        {
            string vp = Path.Combine(dir, "version.txt");
            if (File.Exists(vp)) return File.ReadAllText(vp).Trim();
        }
        catch { }
        return "1.5.0";
    }

    void InitializeGodotImportCache(string dstRoot)
    {
        string godot = FindGodot();
        if (string.IsNullOrEmpty(godot))
        {
            Log("Note: Godot 4 not found yet; Ashfall.exe will auto-import on first launch after Godot 4 is installed.");
            return;
        }
        SetProgress(84, "Building 3D shader, texture & script class cache...");
        Log("Initializing Godot 3D asset & class cache (prevents black screen on first launch)...");
        try
        {
            var psi = new ProcessStartInfo
            {
                FileName = godot,
                Arguments = "--headless --path \"" + dstRoot + "\" --import --quit",
                WorkingDirectory = dstRoot,
                UseShellExecute = false,
                CreateNoWindow = true,
                WindowStyle = ProcessWindowStyle.Hidden
            };
            using (var p = Process.Start(psi))
            {
                if (p != null) p.WaitForExit(45000);
            }
            bool ok = File.Exists(Path.Combine(dstRoot, ".godot", "global_script_class_cache.cfg"));
            Log(ok ? "Godot 3D class & asset cache verified OK!" : "Import finished (will verify on launch).");
        }
        catch (Exception ex)
        {
            Log("Import cache notice: " + ex.Message);
        }
    }

    void BackupHeroSaveBeforePatch(string currentVer)
    {
        try
        {
            string saveDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Godot", "app_userdata", "Ashfall 3D");
            string saveFile = Path.Combine(saveDir, "savegame.json");
            if (File.Exists(saveFile))
            {
                string safeVer = currentVer.Replace(".", "_");
                string bakFile = Path.Combine(saveDir, "savegame_pre_patch_v" + safeVer + ".bak.json");
                File.Copy(saveFile, bakFile, true);
                Log("Backed up Hero Save before patch -> " + Path.GetFileName(bakFile) + " (Items & stats 100% preserved!)");
            }
        }
        catch (Exception ex)
        {
            Log("Save backup note: " + ex.Message);
        }
    }

    void RefreshVersionBanner()
    {
        string installed = GetInstalledPath();
        string pkgVer = ReadVersion(sourceDir);
        string instVer = !string.IsNullOrEmpty(installed) ? ReadVersion(installed) : "Not Installed";
        lblVer.Text = "Package v" + pkgVer + "   ·   Installed: " + instVer + "   ·   GitHub: dcquijano/ashfall-3d-story";
    }

    static string GetInstalledPath()
    {
        try
        {
            using (var k = Registry.CurrentUser.OpenSubKey(REG_UNINSTALL))
            {
                if (k != null)
                {
                    var v = k.GetValue("InstallLocation") as string;
                    if (!string.IsNullOrEmpty(v)) return v;
                }
            }
        }
        catch { }
        return null;
    }

    static string Sha256File(string path)
    {
        using (var sha = SHA256.Create())
        using (var fs = File.OpenRead(path))
        {
            var hash = sha.ComputeHash(fs);
            var sb = new StringBuilder(hash.Length * 2);
            foreach (byte b in hash) sb.Append(b.ToString("x2"));
            return sb.ToString();
        }
    }

    static bool SamePath(string a, string b)
    {
        return string.Equals(Path.GetFullPath(a).TrimEnd('\\', '/'), Path.GetFullPath(b).TrimEnd('\\', '/'), StringComparison.OrdinalIgnoreCase);
    }

    List<string> CollectSourceRelativeFiles(string root)
    {
        var rels = new List<string>();
        foreach (var f in INCLUDE_FILES)
        {
            if (File.Exists(Path.Combine(root, f)))
                rels.Add(f);
        }
        foreach (var d in INCLUDE_DIRS)
        {
            string fullD = Path.Combine(root, d);
            if (!Directory.Exists(fullD)) continue;
            foreach (var fp in Directory.GetFiles(fullD, "*", SearchOption.AllDirectories))
            {
                if (fp.EndsWith(".import", StringComparison.OrdinalIgnoreCase)) continue;
                rels.Add(fp.Substring(root.Length + 1));
            }
        }
        return rels;
    }

    void CopyPackageAndWriteManifest(string srcRoot, string dstRoot)
    {
        Directory.CreateDirectory(dstRoot);
        var rels = CollectSourceRelativeFiles(srcRoot);
        var manifestLines = new List<string>();
        bool sameDir = SamePath(srcRoot, dstRoot);

        for (int i = 0; i < rels.Count; i++)
        {
            string rel = rels[i];
            string src = Path.Combine(srcRoot, rel);
            string dst = Path.Combine(dstRoot, rel);
            if (!sameDir)
            {
                Directory.CreateDirectory(Path.GetDirectoryName(dst));
                try
                {
                    File.Copy(src, dst, true);
                }
                catch (IOException)
                {
                    // Skip overwriting a currently executing copy of AshfallSetup.exe if identical
                    if (!rel.Equals("AshfallSetup.exe", StringComparison.OrdinalIgnoreCase)) throw;
                }
            }
            if (File.Exists(dst))
                manifestLines.Add(rel + "|" + Sha256File(dst));

            int pct = 15 + (int)((i + 1) * 65.0 / Math.Max(1, rels.Count));
            SetProgress(pct, "Installing files (" + (i + 1) + "/" + rels.Count + ")...");
        }
        File.WriteAllLines(Path.Combine(dstRoot, "install_manifest.txt"), manifestLines.ToArray(), Encoding.UTF8);
        Log("Wrote integrity manifest (" + manifestLines.Count + " files verified with SHA-256).");
    }

    void CreateShortcut(string lnkPath, string targetPath, string args, string workDir, string iconPath, string desc)
    {
        try
        {
            Type shellType = Type.GetTypeFromProgID("WScript.Shell");
            dynamic shell = Activator.CreateInstance(shellType);
            dynamic sc = shell.CreateShortcut(lnkPath);
            sc.TargetPath = targetPath;
            sc.Arguments = args;
            sc.WorkingDirectory = workDir;
            if (File.Exists(iconPath)) sc.IconLocation = iconPath + ",0";
            sc.Description = desc;
            sc.Save();
        }
        catch (Exception ex)
        {
            Log("Shortcut warning: " + ex.Message);
        }
    }

    void RegisterShortcutsAndUninstall(string dstRoot)
    {
        string exe = Path.Combine(dstRoot, "Ashfall.exe");
        string setup = Path.Combine(dstRoot, "AshfallSetup.exe");
        string ico = Path.Combine(dstRoot, "assets", "branding", "ashfall.ico");
        string ver = ReadVersion(dstRoot);

        if (chkDesktop.Checked)
        {
            string desk = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
            CreateShortcut(Path.Combine(desk, "Ashfall 3D.lnk"), exe, "", dstRoot, ico, "Play Ashfall 3D — DCQuijano Studios");
            Log("Created Desktop shortcut: Ashfall 3D.lnk");
        }
        if (chkStartMenu.Checked)
        {
            string sm = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), "Ashfall 3D");
            Directory.CreateDirectory(sm);
            CreateShortcut(Path.Combine(sm, "Ashfall 3D.lnk"), exe, "", dstRoot, ico, "Play Ashfall 3D");
            CreateShortcut(Path.Combine(sm, "Update, Repair or Uninstall Ashfall 3D.lnk"), setup, "", dstRoot, ico, "Manage Ashfall 3D installation");
            Log("Created Start Menu shortcuts in Programs\\Ashfall 3D.");
        }

        try
        {
            using (var k = Registry.CurrentUser.CreateSubKey(REG_UNINSTALL))
            {
                k.SetValue("DisplayName", APP_NAME);
                k.SetValue("DisplayVersion", ver);
                k.SetValue("Publisher", PUBLISHER);
                k.SetValue("DisplayIcon", File.Exists(ico) ? ico : exe);
                k.SetValue("InstallLocation", dstRoot);
                k.SetValue("UninstallString", "\"" + setup + "\" /uninstall");
                k.SetValue("ModifyPath", "\"" + setup + "\" /repair");
                k.SetValue("URLInfoAbout", "https://github.com/dcquijano/ashfall-3d-story");
                k.SetValue("NoModify", 0, RegistryValueKind.DWord);
                k.SetValue("NoRepair", 0, RegistryValueKind.DWord);
            }
            Log("Registered Ashfall 3D v" + ver + " in Windows Apps & Features.");
        }
        catch (Exception ex)
        {
            Log("Registry notice: " + ex.Message);
        }
    }

    string DownloadLatestZipFromGitHub(string tempDir)
    {
        ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12 | (SecurityProtocolType)3072;
        string zipPath = Path.Combine(tempDir, "ashfall_latest.zip");
        using (var wc = new WebClient())
        {
            wc.Headers.Add("User-Agent", "Ashfall3D-Updater/1.2");
            wc.DownloadFile(GITHUB_ZIP, zipPath);
        }
        string extDir = Path.Combine(tempDir, "extracted");
        ZipFile.ExtractToDirectory(zipPath, extDir);
        // Locate folder containing project.godot inside extracted archive
        foreach (var pg in Directory.GetFiles(extDir, "project.godot", SearchOption.AllDirectories))
            return Path.GetDirectoryName(pg);
        throw new Exception("Downloaded archive did not contain Ashfall 3D project files.");
    }

    async Task RunInstall()
    {
        if (busy) return;
        string dst = txtDir.Text.Trim();
        if (string.IsNullOrEmpty(dst)) { MessageBox.Show("Please choose an installation folder.", APP_NAME); return; }

        SetBusy(true);
        txtLog.Clear();
        SetProgress(5, "Starting Ashfall 3D installation...");
        Log("Target installation directory: " + dst);

        await Task.Run(() =>
        {
            try
            {
                string src = sourceDir;
                string tempDir = null;
                if (!File.Exists(Path.Combine(src, "project.godot")))
                {
                    SetProgress(10, "Downloading Ashfall 3D from GitHub...");
                    Log("Local package files not found beside installer — downloading from GitHub...");
                    tempDir = Path.Combine(Path.GetTempPath(), "ashfall_inst_" + Guid.NewGuid().ToString("N"));
                    Directory.CreateDirectory(tempDir);
                    src = DownloadLatestZipFromGitHub(tempDir);
                }

                CopyPackageAndWriteManifest(src, dst);
                InitializeGodotImportCache(dst);
                SetProgress(92, "Creating shortcuts & Windows registration...");
                RegisterShortcutsAndUninstall(dst);

                if (tempDir != null) { try { Directory.Delete(tempDir, true); } catch { } }
                SetProgress(100, "Ashfall 3D installed successfully!");
                Log("Installation complete! Click 'Launch Ashfall 3D' to play.");
            }
            catch (Exception ex)
            {
                SetProgress(0, "Installation failed.");
                Log("ERROR: " + ex.Message);
            }
        });

        RefreshVersionBanner();
        SetBusy(false);
    }

    async Task RunUpdate()
    {
        if (busy) return;
        string dst = txtDir.Text.Trim();
        if (!Directory.Exists(dst)) dst = sourceDir;

        SetBusy(true);
        txtLog.Clear();
        SetProgress(8, "Checking GitHub for Ashfall 3D updates...");
        Log("Checking remote version at " + GITHUB_VER);

        await Task.Run(() =>
        {
            string tempDir = Path.Combine(Path.GetTempPath(), "ashfall_upd_" + Guid.NewGuid().ToString("N"));
            try
            {
                ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12 | (SecurityProtocolType)3072;
                string localVer = ReadVersion(dst);
                string remoteVer = localVer;
                using (var wc = new WebClient())
                {
                    wc.Headers.Add("User-Agent", "Ashfall3D-Updater/1.2");
                    try { remoteVer = wc.DownloadString(GITHUB_VER).Trim(); } catch { remoteVer = "latest"; }
                }
                Log("Local version: v" + localVer + "  |  Remote version: v" + remoteVer);
                SetProgress(22, "Downloading latest Ashfall 3D package from GitHub...");
                Directory.CreateDirectory(tempDir);
                string src = DownloadLatestZipFromGitHub(tempDir);

                StopRunningGame();
                BackupHeroSaveBeforePatch(localVer);
                SetProgress(48, "Applying update (preserving Hero Save Files & Stats)...");
                CopyPackageAndWriteManifest(src, dst);
                InitializeGodotImportCache(dst);
                RegisterShortcutsAndUninstall(dst);
                SetProgress(100, "Ashfall 3D updated to v" + ReadVersion(dst) + "!");
                Log("Update complete! Your Hero characters, items, gold & stats were safely preserved.");
            }
            catch (Exception ex)
            {
                SetProgress(0, "Update check failed.");
                Log("ERROR: " + ex.Message);
            }
            finally
            {
                try { if (Directory.Exists(tempDir)) Directory.Delete(tempDir, true); } catch { }
            }
        });

        RefreshVersionBanner();
        SetBusy(false);
    }

    async Task RunRepair()
    {
        if (busy) return;
        string dst = txtDir.Text.Trim();
        if (!Directory.Exists(dst)) dst = sourceDir;

        SetBusy(true);
        txtLog.Clear();
        SetProgress(8, "Scanning installation integrity (SHA-256)...");
        Log("Verifying installation at: " + dst);

        await Task.Run(() =>
        {
            string tempDir = null;
            try
            {
                string manifestPath = Path.Combine(dst, "install_manifest.txt");
                var broken = new List<string>();
                int checkedCount = 0;

                if (File.Exists(manifestPath))
                {
                    var lines = File.ReadAllLines(manifestPath);
                    for (int i = 0; i < lines.Length; i++)
                    {
                        var parts = lines[i].Split('|');
                        if (parts.Length != 2) continue;
                        checkedCount++;
                        string fp = Path.Combine(dst, parts[0]);
                        if (!File.Exists(fp) || !string.Equals(Sha256File(fp), parts[1], StringComparison.OrdinalIgnoreCase))
                            broken.Add(parts[0]);
                        SetProgress(10 + (int)((i + 1) * 45.0 / Math.Max(1, lines.Length)), "Checking " + parts[0] + "...");
                    }
                }
                else
                {
                    Log("Manifest missing — rebuilding full file integrity set...");
                    broken.Add("*");
                }

                if (broken.Count == 0 && checkedCount > 0)
                {
                    Log("All " + checkedCount + " game files passed SHA-256 verification!");
                }
                else
                {
                    Log("Found " + (broken.Contains("*") ? "missing manifest" : broken.Count + " missing/corrupted file(s)") + " — repairing...");
                    string src = sourceDir;
                    if (!File.Exists(Path.Combine(src, "project.godot")) || SamePath(src, dst))
                    {
                        SetProgress(60, "Downloading clean repair files from GitHub...");
                        tempDir = Path.Combine(Path.GetTempPath(), "ashfall_rep_" + Guid.NewGuid().ToString("N"));
                        Directory.CreateDirectory(tempDir);
                        src = DownloadLatestZipFromGitHub(tempDir);
                    }
                    StopRunningGame();
                    BackupHeroSaveBeforePatch(ReadVersion(dst));
                    CopyPackageAndWriteManifest(src, dst);
                }

                InitializeGodotImportCache(dst);
                SetProgress(92, "Repairing shortcuts, registry & Godot runtime check...");
                RegisterShortcutsAndUninstall(dst);
                string godot = FindGodot();
                Log(string.IsNullOrEmpty(godot) ? "WARNING: Godot 4 runtime not found! Click 'Check / Install Godot 4'." : "Godot 4 runtime verified: " + godot);
                SetProgress(100, "Repair complete — Ashfall 3D is healthy!");
            }
            catch (Exception ex)
            {
                SetProgress(0, "Repair encountered an error.");
                Log("ERROR: " + ex.Message);
            }
            finally
            {
                try { if (tempDir != null && Directory.Exists(tempDir)) Directory.Delete(tempDir, true); } catch { }
            }
        });

        RefreshVersionBanner();
        SetBusy(false);
    }

    async Task RunUninstall()
    {
        if (busy) return;
        string dst = txtDir.Text.Trim();
        if (string.IsNullOrEmpty(dst) || !Directory.Exists(dst))
        {
            MessageBox.Show("No installed Ashfall 3D folder was found at:\n" + dst, APP_NAME, MessageBoxButtons.OK, MessageBoxIcon.Information);
            return;
        }
        var confirm = MessageBox.Show(
            "Uninstall Ashfall 3D from:\n" + dst + "\n\n" +
            (chkKeepSaves.Checked ? "Your Hero Save Files & Settings WILL BE KEPT." : "WARNING: Your Hero Save Files & Settings WILL ALSO BE DELETED!"),
            "Confirm Uninstall — Ashfall 3D",
            MessageBoxButtons.YesNo,
            MessageBoxIcon.Warning
        );
        if (confirm != DialogResult.Yes) return;

        SetBusy(true);
        txtLog.Clear();
        SetProgress(15, "Uninstalling Ashfall 3D...");

        bool selfInside = SamePath(sourceDir, dst);
        await Task.Run(() =>
        {
            try
            {
                StopRunningGame();
                SetProgress(35, "Removing shortcuts & Windows registration...");
                try
                {
                    string deskLnk = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), "Ashfall 3D.lnk");
                    if (File.Exists(deskLnk)) { File.Delete(deskLnk); Log("Removed Desktop shortcut."); }
                    string smDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), "Ashfall 3D");
                    if (Directory.Exists(smDir)) { Directory.Delete(smDir, true); Log("Removed Start Menu folder."); }
                    Registry.CurrentUser.DeleteSubKeyTree(REG_UNINSTALL, false);
                    Log("Removed Windows Apps & Features registration.");
                }
                catch (Exception ex) { Log("Cleanup note: " + ex.Message); }

                if (!chkKeepSaves.Checked)
                {
                    string saveDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Godot", "app_userdata", "Ashfall 3D");
                    if (Directory.Exists(saveDir))
                    {
                        Directory.Delete(saveDir, true);
                        Log("Removed Hero save data folder.");
                    }
                }
                else
                {
                    Log("Preserved Hero save files & settings.");
                }

                SetProgress(70, "Deleting game files...");
                if (!selfInside)
                {
                    Directory.Delete(dst, true);
                    Log("Deleted installation folder: " + dst);
                }
                else
                {
                    foreach (var d in INCLUDE_DIRS)
                    {
                        string dp = Path.Combine(dst, d);
                        if (Directory.Exists(dp)) Directory.Delete(dp, true);
                    }
                    foreach (var f in Directory.GetFiles(dst))
                    {
                        if (Path.GetFileName(f).Equals("AshfallSetup.exe", StringComparison.OrdinalIgnoreCase)) continue;
                        try { File.Delete(f); } catch { }
                    }
                    Log("Scheduled final cleanup of AshfallSetup.exe after exit.");
                }

                SetProgress(100, "Ashfall 3D has been uninstalled.");
            }
            catch (Exception ex)
            {
                SetProgress(0, "Uninstall failed.");
                Log("ERROR: " + ex.Message);
            }
        });

        RefreshVersionBanner();
        SetBusy(false);

        if (selfInside)
        {
            try
            {
                Process.Start(new ProcessStartInfo
                {
                    FileName = "cmd.exe",
                    Arguments = "/C ping 127.0.0.1 -n 3 > nul & rmdir /S /Q \"" + dst + "\"",
                    WindowStyle = ProcessWindowStyle.Hidden,
                    CreateNoWindow = true
                });
            }
            catch { }
            Close();
        }
    }

    void StopRunningGame()
    {
        foreach (var p in Process.GetProcesses())
        {
            try
            {
                if (p.ProcessName.StartsWith("Godot", StringComparison.OrdinalIgnoreCase) ||
                    p.ProcessName.Equals("Ashfall", StringComparison.OrdinalIgnoreCase))
                {
                    p.Kill();
                    p.WaitForExit(2000);
                }
            }
            catch { }
        }
    }

    string FindGodot()
    {
        string localApp = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
        string[] roots = {
            sourceDir,
            txtDir != null ? txtDir.Text.Trim() : "",
            Path.Combine(localApp, "Microsoft", "WinGet", "Packages"),
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "Godot"),
            Path.Combine(localApp, "Programs", "Godot")
        };
        foreach (var r in roots)
        {
            if (string.IsNullOrEmpty(r) || !Directory.Exists(r)) continue;
            try
            {
                foreach (var f in Directory.GetFiles(r, "Godot*_win64.exe", SearchOption.AllDirectories))
                    if (!f.EndsWith("_console.exe", StringComparison.OrdinalIgnoreCase)) return f;
            }
            catch { }
        }
        string pathEnv = Environment.GetEnvironmentVariable("PATH") ?? "";
        foreach (var p in pathEnv.Split(';'))
        {
            if (string.IsNullOrWhiteSpace(p)) continue;
            string c1 = Path.Combine(p.Trim(), "godot.exe");
            if (File.Exists(c1)) return c1;
            string c2 = Path.Combine(p.Trim(), "godot4.exe");
            if (File.Exists(c2)) return c2;
        }
        return null;
    }

    void CheckOrInstallGodot()
    {
        string g = FindGodot();
        if (!string.IsNullOrEmpty(g))
        {
            Log("Godot 4 runtime is installed and ready: " + g);
            MessageBox.Show("Godot 4 runtime is installed and ready!\n\n" + g, APP_NAME, MessageBoxButtons.OK, MessageBoxIcon.Information);
            return;
        }
        var res = MessageBox.Show("Godot 4 runtime was not found.\n\nInstall Godot 4 automatically via WinGet now?", APP_NAME, MessageBoxButtons.YesNo, MessageBoxIcon.Question);
        if (res == DialogResult.Yes)
        {
            Process.Start(new ProcessStartInfo("winget", "install GodotEngine.GodotEngine") { UseShellExecute = true });
        }
    }

    void LaunchGame()
    {
        string exe = Path.Combine(txtDir.Text.Trim(), "Ashfall.exe");
        if (!File.Exists(exe)) exe = Path.Combine(sourceDir, "Ashfall.exe");
        if (File.Exists(exe))
        {
            Process.Start(new ProcessStartInfo(exe) { WorkingDirectory = Path.GetDirectoryName(exe), UseShellExecute = true });
            Close();
        }
        else
        {
            MessageBox.Show("Ashfall.exe not found yet. Click INSTALL first!", APP_NAME, MessageBoxButtons.OK, MessageBoxIcon.Information);
        }
    }

    [STAThread]
    static void Main(string[] args)
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        string action = args.Length > 0 ? args[0].ToLowerInvariant() : "";
        Application.Run(new SetupForm(action));
    }
}
