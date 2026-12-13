using System;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Windows.Forms;

internal static class Updater {
    const string App = "SRT4 Simulator.exe";
    static readonly string[] Required = {App, "SRT4 Wallpaper.exe", "Support/Updater.exe"};

    static List<string> Stage(string archive, string digest, string stage) {
        var files = new List<string>();
        using (var input = File.OpenRead(archive)) {
            using (var sha = SHA256.Create()) {
                if (BitConverter.ToString(sha.ComputeHash(input)).Replace("-","").ToLowerInvariant() != digest)
                    throw new InvalidDataException("Package checksum mismatch.");
            }
            input.Position = 0;
            using (var zip = new ZipArchive(input)) {
                long bytes = 0;
                foreach (var entry in zip.Entries) {
                    const string prefix = "SRT4-Windows/";
                    string name = entry.FullName.Replace('\\','/');
                    if (!name.StartsWith(prefix,StringComparison.Ordinal))
                        throw new InvalidDataException("Unexpected package layout.");
                    name = name.Substring(prefix.Length);
                    if (name.EndsWith("/") || name == "") continue;
                    if (Array.IndexOf(Required,name)<0 && name!="README.txt" &&
                        !System.Text.RegularExpressions.Regex.IsMatch(name,@"\ALicenses/[a-zA-Z0-9_-]+(\.txt)?\z"))
                        throw new InvalidDataException("Unexpected package file.");
                    bytes = checked(bytes + entry.Length);
                    if (bytes > 600L*1024*1024 || entry.Length == 0 || files.Count >= 64)
                        throw new InvalidDataException("Invalid package size.");
                    var target = Path.Combine(stage,name);
                    Directory.CreateDirectory(Path.GetDirectoryName(target));
                    entry.ExtractToFile(target);
                    files.Add(name);
                }
            }
        }
        foreach (var file in Required)
            if (!files.Contains(file)) throw new InvalidDataException("Incomplete update.");
        return files;
    }

    static void Apply(string root, string stage, List<string> files, bool restart) {
        var backup = Path.Combine(stage,"previous");
        var saved = new List<string>();
        var installed = new List<string>();
        try {
            foreach (string name in files) {
                var target = Path.Combine(root,name);
                Directory.CreateDirectory(Path.GetDirectoryName(target));
                if ((File.GetAttributes(Path.GetDirectoryName(target)) & FileAttributes.ReparsePoint)!=0)
                    throw new IOException("Linked update folder.");
                if (File.Exists(target)) {
                    var old = Path.Combine(backup,name);
                    Directory.CreateDirectory(Path.GetDirectoryName(old));
                    File.Move(target,old);
                    saved.Add(name);
                }
                File.Move(Path.Combine(stage,name),target);
                installed.Add(name);
            }
            if (restart) Process.Start(new ProcessStartInfo(Path.Combine(root,App)) {
                WorkingDirectory=root, UseShellExecute=false
            });
        } catch {
            foreach (string name in installed) File.Delete(Path.Combine(root,name));
            foreach (string name in saved) File.Move(Path.Combine(backup,name),Path.Combine(root,name));
            throw;
        }
    }

    [STAThread]
    static int Main(string[] args) {
        if (args.Length != 3) return 2;
        var root = Directory.GetParent(AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\')).FullName;
        string stage = Path.Combine(root,".srt4-"+Guid.NewGuid().ToString("N"));
        bool done = false;
        try {
            Directory.CreateDirectory(stage);
            var files = Stage(args[1],args[2],stage);
            if (args[0]=="--verify") {
                var test = Path.Combine(stage,"test");
                Directory.CreateDirectory(test);
                File.WriteAllText(Path.Combine(test,App),"old");
                Apply(test,stage,files,false);
                if (new FileInfo(Path.Combine(test,App)).Length <= 3) return 1;
            } else {
                int pid = int.Parse(args[0]);
                Process running = null;
                try { running = Process.GetProcessById(pid); } catch (ArgumentException) {}
                if (running!=null && !running.WaitForExit(30000)) throw new IOException("Simulator is still running.");
                Apply(root,stage,files,true);
            }
            done = true;
            return 0;
        } catch (Exception error) {
            if (args[0]!="--verify")
                MessageBox.Show(error.Message+"\nClose the wallpaper and retry from a writable folder, or download the ZIP from GitHub.",
                    "SRT-4 update",MessageBoxButtons.OK,MessageBoxIcon.Warning);
            return 1;
        } finally {
            if (done || !Directory.Exists(Path.Combine(stage,"previous"))) {
                try { Directory.Delete(stage,true); } catch (IOException) {} catch (UnauthorizedAccessException) {}
            }
        }
    }
}
