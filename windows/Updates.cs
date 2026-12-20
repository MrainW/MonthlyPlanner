using System.Net.Http;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace MonthlyPlanner;

sealed record WindowsUpdate(string Version, string Hash, string Signature)
{
    const string Releases = "https://github.com/MrainW/MonthlyPlanner/releases/";
    const string Name = "MonthlyPlanner-Windows-x64.exe";
    static readonly HttpClient Client = new() { Timeout = TimeSpan.FromMinutes(5) };

    public static WindowsUpdate Verify(string json, string publicKey)
    {
        var item = JsonSerializer.Deserialize<WindowsUpdate>(json) ?? throw new InvalidDataException();
        if (!System.Version.TryParse(item.Version, out var version) || version.Build < 0 ||
            version.Revision >= 0 || version.ToString() != item.Version ||
            item.Hash.Length != 64 || !item.Hash.All(char.IsAsciiHexDigit))
            throw new InvalidDataException("Invalid update metadata.");
        using var key = ECDsa.Create();
        key.ImportSubjectPublicKeyInfo(Convert.FromBase64String(publicKey), out _);
        var data = Encoding.UTF8.GetBytes($"MonthlyPlanner/windows-x64\n{item.Version}\n{item.Hash}\n");
        if (!key.VerifyData(data, Convert.FromBase64String(item.Signature), HashAlgorithmName.SHA256,
                            DSASignatureFormat.IeeeP1363FixedFieldConcatenation))
            throw new CryptographicException("Invalid update signature.");
        return item;
    }

    public static async Task<WindowsUpdate> Check(CancellationToken cancel)
    {
        using var response = await Client.GetAsync(Releases + "latest/download/windows-x64.json",
            HttpCompletionOption.ResponseHeadersRead, cancel);
        response.EnsureSuccessStatusCode();
        await response.Content.LoadIntoBufferAsync(16384, cancel);
        return Verify(await response.Content.ReadAsStringAsync(cancel), Program.Resource("update-public.txt"));
    }

    public async Task<string> Download(CancellationToken cancel)
    {
        var folder = Path.Combine(Program.Root, "Updates");
        Directory.CreateDirectory(folder);
        var path = Path.Combine(folder, Name);
        var temp = path + ".part";
        try
        {
            using var response = await Client.GetAsync(Releases + $"download/v{Version}/{Name}",
                HttpCompletionOption.ResponseHeadersRead, cancel);
            response.EnsureSuccessStatusCode();
            if (response.Content.Headers.ContentLength is not (> 0 and <= 268435456))
                throw new InvalidDataException("Unexpected installer size.");
            await using (var stream = new FileStream(temp, FileMode.Create, FileAccess.Write, FileShare.None))
                await response.Content.CopyToAsync(stream, cancel);
            VerifyFile(temp);
            File.Move(temp, path, true);
            return path;
        }
        finally { File.Delete(temp); }
    }

    public void VerifyFile(string path)
    {
        using var file = File.OpenRead(path);
        if (!Convert.ToHexString(SHA256.HashData(file)).Equals(Hash, StringComparison.OrdinalIgnoreCase))
            throw new CryptographicException("Invalid installer checksum.");
    }
}
