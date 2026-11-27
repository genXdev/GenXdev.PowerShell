using System.Globalization;
using System.Security.Cryptography;
using System.Text;

namespace GenXdev.Helpers
{
    /// <summary>
    /// Persistent least-used cache for synthesized speech audio.
    /// Each entry counts how often it was served from the cache, and the
    /// least-used entries are evicted when the size limit is exceeded.
    /// </summary>
    public static class TextToSpeechAudioCache
    {
        /// <summary>Cache size limit in bytes (100 MB).</summary>
        public const long MaxBytes = 100L * 1024 * 1024;

        public static string CacheDirectory => Path.Combine(
            Environment.GetFolderPath(
                Environment.SpecialFolder.LocalApplicationData),
            "GenXdev.PowerShell",
            "TextToSpeechCache");

        /// <summary>
        /// Builds the cache key for one synthesis request from every
        /// audio-affecting input: voice, text, model, prosody, format.
        /// </summary>
        public static string BuildKey(
            string model, string voiceId, float? speed,
            float? volumeDb, string format, string text)
        {
            return string.Join(
                "|",
                "v3",
                model ?? string.Empty,
                voiceId ?? string.Empty,
                speed?.ToString(
                    "R", CultureInfo.InvariantCulture)
                    ?? string.Empty,
                volumeDb?.ToString(
                    "R", CultureInfo.InvariantCulture)
                    ?? string.Empty,
                (format ?? string.Empty).Trim()
                    .TrimStart('.').ToLowerInvariant(),
                text ?? string.Empty);
        }

        public static bool TryGet(
            string key, string format, out byte[] audio)
        {
            audio = null;

            try
            {
                var path = GetPath(key, format);

                if (!File.Exists(path))
                    return false;

                audio = File.ReadAllBytes(path);

                if (audio.Length == 0)
                {
                    DeleteEntry(path);
                    audio = null;
                    return false;
                }

                File.SetLastAccessTimeUtc(path, System.DateTime.UtcNow);
                IncrementUsage(path);
                return true;
            }
            catch
            {
                audio = null;
                return false;
            }
        }

        public static void Put(string key, string format, byte[] audio)
        {
            if (audio == null || audio.Length == 0)
                return;

            string temporaryFile = null;

            try
            {
                Directory.CreateDirectory(CacheDirectory);

                var path = GetPath(key, format);
                temporaryFile = path + "." +
                    Guid.NewGuid().ToString("N") + ".tmp";

                File.WriteAllBytes(temporaryFile, audio);
                File.Move(temporaryFile, path, overwrite: true);
                temporaryFile = null;

                EnsureUsageFile(path);
                Trim();
            }
            catch
            {
            }
            finally
            {
                if (temporaryFile != null)
                {
                    try { File.Delete(temporaryFile); } catch { }
                }
            }
        }

        /// <summary>
        /// Deletes all cached audio and returns the number of audio bytes
        /// removed.
        /// </summary>
        public static long Clear()
        {
            long removed = 0;

            try
            {
                if (!Directory.Exists(CacheDirectory))
                    return 0;

                foreach (var file in new DirectoryInfo(CacheDirectory)
                    .GetFiles("*", SearchOption.TopDirectoryOnly))
                {
                    try
                    {
                        if (IsAudioFile(file))
                            removed += file.Length;

                        file.Delete();
                    }
                    catch
                    {
                    }
                }
            }
            catch
            {
            }

            return removed;
        }

        private static void Trim()
        {
            var files = new DirectoryInfo(CacheDirectory)
                .GetFiles("*", SearchOption.TopDirectoryOnly)
                .Where(IsAudioFile)
                .ToList();

            var total = files.Sum(file => file.Length);

            if (total <= MaxBytes)
                return;

            foreach (var file in files
                .OrderBy(file => ReadUsage(file.FullName))
                .ThenBy(file => file.LastAccessTimeUtc)
                .ThenBy(file => file.LastWriteTimeUtc))
            {
                if (total <= MaxBytes)
                    break;

                try
                {
                    var length = file.Length;
                    DeleteEntry(file.FullName);
                    total -= length;
                }
                catch
                {
                }
            }
        }

        private static bool IsAudioFile(FileInfo file)
        {
            return file.Extension.Equals(
                ".wav", StringComparison.OrdinalIgnoreCase) ||
                file.Extension.Equals(
                    ".mp3", StringComparison.OrdinalIgnoreCase);
        }

        private static void EnsureUsageFile(string audioPath)
        {
            try
            {
                var usagePath = GetUsagePath(audioPath);

                if (!File.Exists(usagePath))
                    WriteUsage(usagePath, 0);
            }
            catch
            {
            }
        }

        private static void IncrementUsage(string audioPath)
        {
            try
            {
                var usagePath = GetUsagePath(audioPath);
                WriteUsage(usagePath, ReadUsage(audioPath) + 1);
            }
            catch
            {
            }
        }

        private static int ReadUsage(string audioPath)
        {
            try
            {
                var usagePath = GetUsagePath(audioPath);

                if (!File.Exists(usagePath))
                    return 0;

                return int.TryParse(
                    File.ReadAllText(usagePath),
                    NumberStyles.Integer,
                    CultureInfo.InvariantCulture,
                    out var usage)
                    ? usage
                    : 0;
            }
            catch
            {
                return 0;
            }
        }

        private static void WriteUsage(string usagePath, int usage)
        {
            string temporaryFile = usagePath + "." +
                Guid.NewGuid().ToString("N") + ".tmp";

            try
            {
                File.WriteAllText(
                    temporaryFile,
                    usage.ToString(CultureInfo.InvariantCulture));

                File.Move(temporaryFile, usagePath, overwrite: true);
                temporaryFile = null;
            }
            finally
            {
                if (temporaryFile != null)
                {
                    try { File.Delete(temporaryFile); } catch { }
                }
            }
        }

        private static void DeleteEntry(string audioPath)
        {
            try { File.Delete(audioPath); } catch { }
            try { File.Delete(GetUsagePath(audioPath)); } catch { }
        }

        private static string GetUsagePath(string audioPath)
        {
            return audioPath + ".count";
        }

        private static string GetPath(string key, string format)
        {
            return Path.Combine(
                CacheDirectory,
                GetHash(key) + "." + NormalizeFormat(format));
        }

        private static string NormalizeFormat(string format)
        {
            var normalized = (format ?? string.Empty)
                .Trim()
                .TrimStart('.')
                .ToLowerInvariant();

            if (normalized != "wav" && normalized != "mp3")
            {
                throw new ArgumentException(
                    "Unsupported audio format '" + format +
                    "'. Use 'wav' or 'mp3'.", nameof(format));
            }

            return normalized;
        }

        private static string GetHash(string key)
        {
            var bytes = Encoding.UTF8.GetBytes(key ?? string.Empty);
            return Convert.ToHexString(
                SHA256.HashData(bytes)).ToLowerInvariant();
        }
    }
}
