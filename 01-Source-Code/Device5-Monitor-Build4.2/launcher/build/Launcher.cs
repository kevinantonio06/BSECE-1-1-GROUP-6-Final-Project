// CMPE Demo Launcher — console wrapper.
// Finds launcher.ps1 next to the exe and runs it in the same window so the
// colour checklist stays visible. Built with the in-box .NET compiler.
using System;
using System.Diagnostics;
using System.IO;
using System.Text;
using System.Reflection;
using System.Runtime.InteropServices;

[assembly: AssemblyTitle("CMPE Demo Launcher")]
[assembly: AssemblyDescription("Starts Tailscale, Docker, the web container, VS Code and the browser for one CMPE demonstration device.")]
[assembly: AssemblyCompany("CMPE Demonstration Group")]
[assembly: AssemblyProduct("CMPE Demo Launcher")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]
[assembly: AssemblyInformationalVersion("1.0.0")]
[assembly: ComVisible(false)]

internal static class Launcher
{
    private static int Main(string[] args)
    {
        Console.Title = "CMPE Demo Launcher";
        Console.OutputEncoding = Encoding.UTF8;

        string exeDir = Path.GetDirectoryName(System.Reflection.Assembly.GetExecutingAssembly().Location);
        string script = Path.Combine(exeDir, "launcher.ps1");

        if (!File.Exists(script))
        {
            Console.ForegroundColor = ConsoleColor.Red;
            Console.WriteLine();
            Console.WriteLine("  launcher.ps1 was not found next to this exe.");
            Console.WriteLine("  Expected: " + script);
            Console.ResetColor();
            Console.WriteLine();
            Console.WriteLine("  Keep Launcher.exe in the same folder as launcher.ps1");
            Console.WriteLine("  and docker-compose.yml, then run it again.");
            Console.WriteLine();
            Console.Write("  Press Enter to close.");
            Console.ReadLine();
            return 2;
        }

        var psi = new ProcessStartInfo
        {
            FileName = "powershell.exe",
            Arguments = "-NoProfile -ExecutionPolicy Bypass -File \"" + script + "\" " + string.Join(" ", args),
            UseShellExecute = false
        };

        try
        {
            using (Process p = Process.Start(psi))
            {
                p.WaitForExit();
                return p.ExitCode;
            }
        }
        catch (Exception ex)
        {
            Console.ForegroundColor = ConsoleColor.Red;
            Console.WriteLine("  Could not start PowerShell: " + ex.Message);
            Console.ResetColor();
            Console.Write("  Press Enter to close.");
            Console.ReadLine();
            return 3;
        }
    }
}
