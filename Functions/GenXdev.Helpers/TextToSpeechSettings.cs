using System.Globalization;
using System.Net;
using FishAudio;

namespace GenXdev.Helpers
{
    /// <summary>
    /// Shared configuration, key resolution and value conversion for the
    /// Fish Audio text-to-speech cmdlets.
    /// </summary>
    public static class TextToSpeechSettings
    {
        public const string DefaultModel = "s3-pro-free";

        /// <summary>
        /// Fish Audio free-tier models, which accept only the default
        /// speed (1.0) and volume (0 dB).
        /// </summary>
        private static readonly HashSet<string> FreeModelIds = new(
            StringComparer.OrdinalIgnoreCase)
        {
            "s2.1-pro-free",
            "s3-pro-free"
        };

        /// <summary>
        /// Fish Audio's natural output peaks around -10 dBFS. This gain
        /// brings it to full scale, and -Volume adjusts from here.
        /// </summary>
        public const float DefaultVolumeDb = 9f;

        public const string ApiKeyPreferenceName = "FishAudio_ApiKey";

        public const string VoiceIdPreferenceName = "FishAudio_VoiceId";

        public const string MissingApiKeyMessage =
            "Fish Audio API key is not configured." + "\n" +
            "Create an API key at https://fish.audio/app/api-keys " +
            "(a free tier is available)." + "\n" +
            "Store it with: Set-TextToSpeechApiKey -ApiKey '<your-key>'" + "\n" +
            "Or set the environment variable FISH_API_KEY.";

        private static readonly HttpClient SharedHttpClient = new()
        {
            Timeout = TimeSpan.FromSeconds(120)
        };

        /// <summary>
        /// Resolves the API key: explicit value, environment, preference.
        /// </summary>
        public static string ResolveApiKey(string explicitKey, string preferenceValue)
        {
            if (!string.IsNullOrWhiteSpace(explicitKey))
                return explicitKey.Trim();

            var environmentKey = Environment.GetEnvironmentVariable("FISH_API_KEY");
            if (!string.IsNullOrWhiteSpace(environmentKey))
                return environmentKey.Trim();

            environmentKey = Environment.GetEnvironmentVariable("FISH_AUDIO_API_KEY");
            if (!string.IsNullOrWhiteSpace(environmentKey))
                return environmentKey.Trim();

            if (!string.IsNullOrWhiteSpace(preferenceValue))
                return preferenceValue.Trim();

            throw new InvalidOperationException(MissingApiKeyMessage);
        }

        /// <summary>
        /// Creates a Fish Audio client that shares the module HttpClient.
        /// </summary>
        public static FishAudioClient CreateClient(string apiKey)
        {
            if (string.IsNullOrWhiteSpace(apiKey))
                throw new InvalidOperationException(MissingApiKeyMessage);

            return new FishAudioClient(
                apiKey,
                SharedHttpClient,
                disposeHttpClient: false);
        }

        /// <summary>
        /// Returns true when the model is a Fish Audio free-tier model.
        /// </summary>
        public static bool IsFreeModel(string modelId)
        {
            return !string.IsNullOrWhiteSpace(modelId) &&
                FreeModelIds.Contains(modelId.Trim());
        }

        /// <summary>
        /// Converts Edge-style '+50%' / '-20%' rate to Fish Audio speed.
        /// </summary>
        public static float? ToSpeed(string rate)
        {
            if (string.IsNullOrWhiteSpace(rate))
                return null;

            var speed = 1d + (ParsePercent(rate) / 100d);
            return (float)Math.Clamp(speed, 0.5d, 2.0d);
        }

        /// <summary>
        /// Converts Edge-style volume percentages to a dB offset.
        /// </summary>
        public static float? ToVolumeDb(string volume)
        {
            if (string.IsNullOrWhiteSpace(volume))
                return null;

            var amplitude = Math.Clamp(
                1d + (ParsePercent(volume) / 100d), 0.01d, 10d);
            var decibels = 20d * Math.Log10(amplitude);
            return (float)Math.Clamp(decibels, -40d, 20d);
        }

        /// <summary>
        /// Resolves language names or BCP 47 tags to the primary
        /// two-letter codes that Fish Audio uses for voices.
        /// </summary>
        public static string[] ResolveLanguageCodes(
            string[] languages,
            IDictionary<string, string> dictionary)
        {
            if (languages == null || languages.Length == 0)
                return Array.Empty<string>();

            var validCodes = new HashSet<string>(
                StringComparer.OrdinalIgnoreCase);

            foreach (var tag in dictionary.Values)
            {
                var separator = tag.IndexOf('-');
                validCodes.Add(
                    separator < 0 ? tag : tag.Substring(0, separator));
            }

            var result = new List<string>();

            foreach (var language in languages)
            {
                if (string.IsNullOrWhiteSpace(language))
                    continue;

                var key = language.Trim();

                if (!validCodes.Contains(key) &&
                    !dictionary.TryGetValue(key, out _))
                {
                    throw new ArgumentException(
                        "Unknown language '" + language +
                        "'. Use an English language name like " +
                        "'English' or a code like 'en'. See " +
                        "Get-BCP47LanguageDictionary.", nameof(languages));
                }

                var tag = dictionary.TryGetValue(key, out var mapped)
                    ? mapped
                    : key;

                var separator = tag.IndexOf('-');
                result.Add((separator < 0
                    ? tag
                    : tag.Substring(0, separator)).ToLowerInvariant());
            }

            return result.ToArray();
        }

        /// <summary>
        /// Resolves a relative volume percentage to the dB value sent to
        /// Fish Audio, relative to <see cref="DefaultVolumeDb"/>.
        /// </summary>
        public static float ResolveVolumeDb(string volume)
        {
            return Math.Clamp(
                DefaultVolumeDb + (ToVolumeDb(volume) ?? 0f),
                -20f, 20f);
        }

        private static double ParsePercent(string value)
        {
            var trimmed = value.Trim().TrimEnd('%').Trim();

            if (!double.TryParse(
                trimmed,
                NumberStyles.Float,
                CultureInfo.InvariantCulture,
                out var percent))
            {
                throw new ArgumentException(
                    "Invalid percentage value '" + value +
                    "'. Use a value like '+50%' or '-20%'.", nameof(value));
            }

            return percent;
        }
    }

    /// <summary>
    /// A Fish Audio voice model that can be used for speech synthesis.
    /// </summary>
    public class TextToSpeechVoiceInfo
    {
        public string Id { get; set; }
        public string Title { get; set; }
        public string Description { get; set; }
        public string[] Languages { get; set; }
        public string[] Tags { get; set; }
        public string AuthorId { get; set; }
        public string Author { get; set; }
        public int TaskCount { get; set; }
        public int LikeCount { get; set; }
        public string SampleUrl { get; set; }
        public string DefaultText { get; set; }
    }

    /// <summary>
    /// Lists and resolves Fish Audio voice models.
    /// </summary>
    public static class TextToSpeechVoiceCatalog
    {
        public static List<TextToSpeechVoiceInfo> List(
            string apiKey,
            string title,
            string[] languages,
            string[] tags,
            bool mine,
            int pageSize,
            int pageNumber,
            CancellationToken cancellationToken)
        {
            using var client = TextToSpeechSettings.CreateClient(apiKey);

            var response = client.Model.GetModelAsync(
                pageSize: pageSize,
                pageNumber: pageNumber,
                title: string.IsNullOrWhiteSpace(title) ? null : title,
                tag: ToFilter(tags),
                self: mine,
                language: ToFilter(languages),
                sortBy: GetModelSortBy.Score,
                cancellationToken: cancellationToken).GetAwaiter().GetResult();

            return response?.Items?.Select(MapModel).ToList()
                ?? new List<TextToSpeechVoiceInfo>();
        }

        public static List<TextToSpeechVoiceInfo> GetById(
            string apiKey, string id, CancellationToken cancellationToken)
        {
            using var client = TextToSpeechSettings.CreateClient(apiKey);

            try
            {
                var model = client.Model.GetModelByIdAsync(
                    id,
                    cancellationToken: cancellationToken)
                    .GetAwaiter().GetResult();

                return new List<TextToSpeechVoiceInfo> { MapModel(model) };
            }
            catch (ApiException exception)
                when (exception.StatusCode == HttpStatusCode.NotFound)
            {
                throw new InvalidOperationException(
                    "Voice '" + id + "' was not found.", exception);
            }
        }

        private static TextToSpeechVoiceInfo MapModel(ModelEntity model)
        {
            return new TextToSpeechVoiceInfo
            {
                Id = model.Id,
                Title = model.Title,
                Description = model.Description,
                Languages = model.Languages?.ToArray() ?? Array.Empty<string>(),
                Tags = model.Tags?.ToArray() ?? Array.Empty<string>(),
                AuthorId = model.Author?.Id,
                Author = model.Author?.Nickname,
                TaskCount = model.TaskCount,
                LikeCount = model.LikeCount,
                SampleUrl = model.Samples?.FirstOrDefault()?.Audio,
                DefaultText = model.DefaultText
            };
        }

        private static TextToSpeechVoiceInfo MapModel(GetModelResponse2 model)
        {
            return new TextToSpeechVoiceInfo
            {
                Id = model.Id,
                Title = model.Title,
                Description = model.Description,
                Languages = model.Languages?.ToArray() ?? Array.Empty<string>(),
                Tags = model.Tags?.ToArray() ?? Array.Empty<string>(),
                AuthorId = model.Author?.Id,
                Author = model.Author?.Nickname,
                TaskCount = model.TaskCount,
                LikeCount = model.LikeCount,
                SampleUrl = model.Samples?.FirstOrDefault()?.Audio,
                DefaultText = model.DefaultText
            };
        }

        private static AnyOf<IList<string>, string, object>? ToFilter(
            string[] values)
        {
            if (values == null || values.Length == 0)
                return null;

            var cleaned = values
                .Where(value => !string.IsNullOrWhiteSpace(value))
                .Select(value => value.Trim())
                .ToList();

            if (cleaned.Count == 0)
                return null;

            return new AnyOf<IList<string>, string, object>(
                (IList<string>)cleaned);
        }

    }
}
