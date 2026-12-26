using System.IO;
using System.Net;
using System.Net.Http;
using System.Security.Cryptography;
using System.Text.Json;
using YM_Link;

internal static class UpdateTests
{
    private sealed class Fake(Func<Uri, HttpResponseMessage> reply) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
            => Task.FromResult(reply(request.RequestUri!));
    }

    private static void Assert(bool valid)
    {
        if (!valid) throw new InvalidOperationException("Update contract violated");
    }

    private static void Reject(Action action)
    {
        try { action(); }
        catch (Exception ex) when (ex is CryptographicException or InvalidDataException) { return; }
        throw new InvalidOperationException("Accepted invalid update");
    }

    internal static void Run()
    {
        using var key = ECDsa.Create(ECCurve.NamedCurves.nistP256);
        byte[] asset = [1, 2, 3];
        byte[] Envelope(string version, bool tampered = false)
        {
            var payload = JsonSerializer.SerializeToUtf8Bytes(new Dictionary<string, object> {
                ["version"] = version, ["revision"] = new string('b', 40),
                ["windows-x64"] = new { bytes = asset.Length, sha256 = Convert.ToHexString(SHA256.HashData(asset)).ToLowerInvariant() }
            });
            var signature = key.SignData(payload, HashAlgorithmName.SHA256, DSASignatureFormat.Rfc3279DerSequence);
            if (tampered) payload[2] ^= 1;
            return JsonSerializer.SerializeToUtf8Bytes(new { payload, signature });
        }
        LinkRelease? Verify(byte[] data) => LinkRelease.Verify(data, key.ExportSubjectPublicKeyInfoPem(), new Version(0, 2, 0, 0));
        var patch = Envelope("0.2.1");
        Assert(Verify(patch)?.Url.AbsolutePath.EndsWith("/v0.2.1/YM_Link-0.2.1-windows-x64-bbbbbbbbbbbb-setup.exe") == true);
        Assert(LinkRelease.Verify(patch, key.ExportSubjectPublicKeyInfoPem(), new Version(0, 2, 1, 0)) == null);
        var update = Verify(Envelope("0.10.0"))!;
        Assert(LinkRelease.Verify(Envelope("0.10.0"), key.ExportSubjectPublicKeyInfoPem(), new Version(0, 2, 0), "0.10.0") == null);
        Assert(LinkRelease.Verify(Envelope("0.10.1"), key.ExportSubjectPublicKeyInfoPem(), new Version(0, 2, 0), "0.10.0") != null);
        Assert(update.Url.AbsolutePath.EndsWith("/YM_Link-0.10.0-windows-x64-bbbbbbbbbbbb-setup.exe"));
        Assert(Verify(Envelope("0.1.9")) == null && Verify(Envelope("0.2.0")) == null);
        foreach (var v in new[] { "1.0", "0.02.1", "0.3.0-rc", "1.0.0/other" }) Reject(() => Verify(Envelope(v)));
        Reject(() => Verify(Envelope("0.3.0", true)));
        Reject(() => LinkRelease.Verify(Envelope("0.3.0"), LinkRelease.PublicKey(), new Version(0, 2, 0)));
        update.CheckFile(new MemoryStream(asset));
        Reject(() => update.CheckFile(new MemoryStream([1, 2, 4])));
        Reject(() => update.CheckFile(new MemoryStream([1, 2])));
        Assert(!LinkRelease.Allowed(new Uri("http://github.com")));
        Assert(!LinkRelease.Allowed(new Uri("https://github.com.invalid")));

        bool Fetch(Func<Uri, HttpResponseMessage> reply, Uri url, int size)
        {
            using var client = new HttpClient(new Fake(reply));
            using var output = new MemoryStream();
            return LinkRelease.Download(client, url, output, size, CancellationToken.None).GetAwaiter().GetResult();
        }
        Assert(!Fetch(_ => new(HttpStatusCode.NotFound), LinkRelease.Feed, 20));
        Reject(() => Fetch(_ => new(HttpStatusCode.NotFound), update.Url, 20));
        Reject(() => Fetch(_ => new(HttpStatusCode.OK) { Content = new ByteArrayContent(asset) }, update.Url, 2));
        Reject(() => Fetch(_ => new(HttpStatusCode.Redirect) { Headers = { Location = new Uri("https://invalid.example") } }, update.Url, 20));
        Assert(Fetch(uri => uri == update.Url
            ? new(HttpStatusCode.Redirect) { Headers = { Location = new Uri("https://release-assets.githubusercontent.com/package") } }
            : new(HttpStatusCode.OK) { Content = new ByteArrayContent(asset) }, update.Url, 3));
        Console.WriteLine("PASS: signed update, digest, redirect and size checks");
    }
}
