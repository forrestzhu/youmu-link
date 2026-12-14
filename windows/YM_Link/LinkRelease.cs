using System.IO;
using System.Net;
using System.Net.Http;
using System.Security.Cryptography;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace YM_Link;

internal sealed record LinkRelease(Version Version, Uri Url, long Length, string Digest)
{
    internal const string Releases = "https://github.com/forrestzhu/youmu-link/releases";
    internal static readonly Uri Feed = new(Releases + "/latest/download/ym-link-update.json");

    internal static string PublicKey()
    {
        using var reader = new StreamReader(typeof(LinkRelease).Assembly.GetManifestResourceStream("YM_Link.update-public.pem")!);
        return reader.ReadToEnd();
    }

    internal static LinkRelease? Verify(byte[] data, string key, Version current, string? skipped = null)
    {
        using var envelope = JsonDocument.Parse(data);
        var payload = envelope.RootElement.GetProperty("payload").GetBytesFromBase64();
        var signature = envelope.RootElement.GetProperty("signature").GetBytesFromBase64();
        using var signer = ECDsa.Create();
        signer.ImportFromPem(key);
        if (!signer.VerifyData(payload, signature, HashAlgorithmName.SHA256, DSASignatureFormat.Rfc3279DerSequence))
            throw new CryptographicException();
        using var manifest = JsonDocument.Parse(payload);
        var root = manifest.RootElement;
        var version = root.GetProperty("version").GetString()!;
        var revision = root.GetProperty("revision").GetString()!;
        var asset = root.GetProperty("windows-x64");
        var length = asset.GetProperty("bytes").GetInt64();
        var digest = asset.GetProperty("sha256").GetString()!;
        if (!Regex.IsMatch(version, @"\A(?:0|[1-9][0-9]{0,3})(?:\.(?:0|[1-9][0-9]{0,3})){2}\z") ||
            !Regex.IsMatch(revision, @"\A[0-9a-f]{40}\z") || !Regex.IsMatch(digest, @"\A[0-9a-f]{64}\z") ||
            length is < 1 or > 160 * 1024 * 1024) throw new InvalidDataException();
        var next = Version.Parse(version);
        if (next <= current || version == skipped) return null;
        var url = new Uri($"{Releases}/download/v{version}/YM_Link-{version}-windows-x64-{revision[..12]}-setup.exe");
        return new(next, url, length, digest);
    }

    internal void CheckFile(Stream stream)
    {
        stream.Position = 0;
        if (stream.Length != Length || !Convert.ToHexString(SHA256.HashData(stream)).Equals(Digest, StringComparison.OrdinalIgnoreCase))
            throw new InvalidDataException();
    }

    internal static bool Allowed(Uri uri) => uri.IsAbsoluteUri && uri.Scheme == "https" && uri.IsDefaultPort &&
        uri.UserInfo.Length == 0 && uri.Host is "github.com" or "release-assets.githubusercontent.com" or "objects.githubusercontent.com";

    internal static async Task<bool> Download(HttpClient client, Uri source, Stream output, long limit, CancellationToken cancel)
    {
        var uri = source;
        using var deadline = CancellationTokenSource.CreateLinkedTokenSource(cancel);
        deadline.CancelAfter(TimeSpan.FromMinutes(10));
        for (var i = 0; i < 5 && Allowed(uri); i++)
        {
            using var response = await client.GetAsync(uri, HttpCompletionOption.ResponseHeadersRead, deadline.Token).ConfigureAwait(false);
            if (response.StatusCode == HttpStatusCode.NotFound && source == Feed) return false;
            if ((int)response.StatusCode is 301 or 302 or 303 or 307 or 308 && response.Headers.Location is { } redirect)
            {
                uri = new Uri(uri, redirect);
                continue;
            }
            if (response.StatusCode != HttpStatusCode.OK || response.Content.Headers.ContentLength > limit)
                throw new InvalidDataException();
            using var stream = await response.Content.ReadAsStreamAsync(deadline.Token).ConfigureAwait(false);
            byte[] buffer = new byte[65536];
            int bytes;
            while ((bytes = await stream.ReadAsync(buffer, deadline.Token).ConfigureAwait(false)) > 0)
            {
                if ((limit -= bytes) < 0) throw new InvalidDataException();
                await output.WriteAsync(buffer.AsMemory(0, bytes), deadline.Token).ConfigureAwait(false);
            }
            return true;
        }
        throw new InvalidDataException();
    }
}
