using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

class Launcher {
    [STAThread]
    static int Main(string[] args) {
        bool update = args.Length == 1 && args[0].TrimEnd('/') == "modelmorphosis://update";
        if (args.Length != 0 && !update) return 2;
        var file = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Launch.ps1");
        try {
            var info = new ProcessStartInfo("powershell.exe", "-NoProfile -ExecutionPolicy Bypass -File \"" + file + "\"" + (update ? " -Update" : ""));
            using (var process = Process.Start(info)) { process.WaitForExit(); return process.ExitCode; }
        } catch (Exception e) { MessageBox.Show(e.Message, "ModelMorphosis"); return 1; }
    }
}
