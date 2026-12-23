using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using System.Windows.Forms;

internal static class FateDecisionLauncher
{
    private const string Repository = "jhnjslee/fateDecision";
    private const string GameName = "FateDecision.exe";
    private const string PackName = "FateDecision.pck";
    private static readonly Regex Revision = new Regex("^[a-f0-9]{40}$");

    public sealed class BuildRun
    {
        public long databaseId { get; set; }
        public string headSha { get; set; }
    }

    [STAThread]
    private static void Main()
    {
        string versions = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "versions");
        try
        {
            Directory.CreateDirectory(versions);
            string build;
            try
            {
                build = FindLatestBuild(versions);
            }
            catch (Exception)
            {
                build = Directory.GetDirectories(versions)
                    .Where(path => IsBuild(path, Path.GetFileName(path)))
                    .OrderByDescending(Directory.GetLastWriteTimeUtc)
                    .FirstOrDefault();
            }

            if (build == null)
                throw new InvalidOperationException("No Windows build is installed. Connect to the internet and open the launcher again.");
            Process.Start(new ProcessStartInfo
            {
                FileName = Path.Combine(build, GameName),
                WorkingDirectory = build,
                UseShellExecute = false
            });
        }
        catch (Exception error)
        {
            MessageBox.Show(error.Message, "FateDecision", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }

    private static string FindLatestBuild(string versions)
    {
        const string query = "run list -R " + Repository +
            " -w build-windows.yml -b main -s success -L 1 --json databaseId,headSha";
        var runs = new JavaScriptSerializer().Deserialize<BuildRun[]>(RunGitHub(query, 10000));
        if (runs.Length != 1 || runs[0].databaseId <= 0 || !Revision.IsMatch(runs[0].headSha ?? ""))
            throw new InvalidDataException("No successful Windows build was found.");

        string revision = runs[0].headSha;
        string destination = Path.Combine(versions, revision);
        if (IsBuild(destination, revision))
            return destination;

        string staging = Path.Combine(versions, ".download-" + Guid.NewGuid().ToString("N"));
        try
        {
            Directory.CreateDirectory(staging);
            RunGitHub("run download " + runs[0].databaseId + " -R " + Repository +
                " -n fate-decision-windows-x64 -D \"" + staging + "\"", 120000);
            if (!IsBuild(staging, revision))
                throw new InvalidDataException("The downloaded files do not match the Windows build.");
            try
            {
                Directory.Move(staging, destination);
            }
            catch (IOException)
            {
                if (!IsBuild(destination, revision))
                    throw;
            }
            return destination;
        }
        finally
        {
            if (Directory.Exists(staging))
                Directory.Delete(staging, true);
        }
    }

    private static bool IsBuild(string directory, string revision)
    {
        string manifest = Path.Combine(directory, "REVISION.txt");
        return Revision.IsMatch(revision) && File.Exists(manifest) &&
            File.ReadAllText(manifest).Trim() == revision &&
            File.Exists(Path.Combine(directory, GameName)) &&
            File.Exists(Path.Combine(directory, PackName));
    }

    private static string RunGitHub(string arguments, int timeout)
    {
        string gh = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "GitHub CLI", "gh.exe");
        var info = new ProcessStartInfo
        {
            FileName = File.Exists(gh) ? gh : "gh.exe",
            Arguments = arguments,
            UseShellExecute = false,
            CreateNoWindow = true,
            RedirectStandardOutput = true,
            RedirectStandardError = true
        };
        info.EnvironmentVariables["GH_PROMPT_DISABLED"] = "1";
        using (var process = Process.Start(info))
        {
            var output = process.StandardOutput.ReadToEndAsync();
            var errors = process.StandardError.ReadToEndAsync();
            if (!process.WaitForExit(timeout))
            {
                process.Kill();
                throw new TimeoutException("GitHub did not respond in time.");
            }
            errors.GetAwaiter().GetResult();
            if (process.ExitCode != 0)
                throw new IOException("GitHub CLI could not retrieve the Windows build.");
            return output.GetAwaiter().GetResult();
        }
    }
}
