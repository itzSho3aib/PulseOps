using System;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows.Forms;

[assembly: AssemblyTitle("PulseOps Installer")]
[assembly: AssemblyDescription("Installs the PulseOps Windows desktop application")]
[assembly: AssemblyProduct("PulseOps")]
[assembly: AssemblyCompany("PulseOps")]
[assembly: AssemblyVersion("__ASSEMBLY_VERSION__")]
[assembly: AssemblyFileVersion("__ASSEMBLY_VERSION__")]
[assembly: AssemblyInformationalVersion("__INFORMATIONAL_VERSION__")]

namespace PulseOpsInstaller
{
    internal static class Program
    {
        private const string PayloadResource = "PulseOps.Windows.zip";

        [STAThread]
        private static void Main(string[] args)
        {
            try
            {
                string extractOnly = null;
                for (int i = 0; i < args.Length - 1; i++)
                {
                    if (string.Equals(args[i], "--extract-only", StringComparison.OrdinalIgnoreCase))
                    {
                        extractOnly = args[i + 1];
                        break;
                    }
                }

                string target = extractOnly;
                if (string.IsNullOrWhiteSpace(target))
                {
                    target = Path.Combine(
                        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                        "PulseOps");
                    StopRunningApp();
                }

                ExtractPayload(target);

                if (string.IsNullOrWhiteSpace(extractOnly))
                {
                    string appPath = Path.Combine(target, "PulseOps.exe");
                    Process.Start(new ProcessStartInfo
                    {
                        FileName = appPath,
                        WorkingDirectory = target,
                        UseShellExecute = true
                    });
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "تعذر تثبيت PulseOps.\r\n\r\n" + ex.Message,
                    "PulseOps Installer",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error);
                Environment.ExitCode = 1;
            }
        }

        private static void StopRunningApp()
        {
            int currentId = Process.GetCurrentProcess().Id;
            string currentPath = null;
            try
            {
                currentPath = Process.GetCurrentProcess().MainModule.FileName;
            }
            catch
            {
            }

            foreach (Process process in Process.GetProcessesByName("PulseOps"))
            {
                try
                {
                    if (process.Id == currentId)
                    {
                        continue;
                    }

                    string processPath = null;
                    try
                    {
                        processPath = process.MainModule.FileName;
                    }
                    catch
                    {
                    }

                    if (currentPath != null && processPath != null &&
                        string.Equals(processPath, currentPath, StringComparison.OrdinalIgnoreCase))
                    {
                        continue;
                    }

                    process.Kill();
                    process.WaitForExit(4000);
                }
                catch
                {
                }
            }
        }

        private static void ExtractPayload(string target)
        {
            string fullTarget = Path.GetFullPath(target);
            Directory.CreateDirectory(fullTarget);

            Assembly assembly = Assembly.GetExecutingAssembly();
            using (Stream stream = assembly.GetManifestResourceStream(PayloadResource))
            {
                if (stream == null)
                {
                    throw new InvalidOperationException("Installer payload is missing.");
                }

                using (ZipArchive archive = new ZipArchive(stream, ZipArchiveMode.Read))
                {
                    foreach (ZipArchiveEntry entry in archive.Entries)
                    {
                        string relative = entry.FullName.Replace('/', Path.DirectorySeparatorChar);
                        string destination = Path.GetFullPath(Path.Combine(fullTarget, relative));

                        if (!destination.StartsWith(fullTarget, StringComparison.OrdinalIgnoreCase))
                        {
                            throw new InvalidOperationException("Installer payload contains an invalid path.");
                        }

                        if (string.IsNullOrEmpty(entry.Name))
                        {
                            Directory.CreateDirectory(destination);
                            continue;
                        }

                        string directory = Path.GetDirectoryName(destination);
                        if (!string.IsNullOrEmpty(directory))
                        {
                            Directory.CreateDirectory(directory);
                        }

                        entry.ExtractToFile(destination, true);
                    }
                }
            }
        }
    }
}
