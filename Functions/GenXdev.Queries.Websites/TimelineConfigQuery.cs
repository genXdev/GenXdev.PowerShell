using System;
using System.Collections.Generic;
using System.Globalization;
using System.Reflection;
using System.Text;
using System.Text.Json;

namespace GenXdev
{
    /// <summary>
    /// Serialises a <see cref="TimelineConfig"/> into the compact query payload
    /// understood by the timeline web app.
    /// </summary>
    public static class TimelineConfigQuery
    {
        /// <summary>
        /// Returns the compact JSON object for the set properties only.
        /// </summary>
        public static string ToCompactJson(TimelineConfig config)
        {
            if (config == null)
            {
                return "{}";
            }

            var values = new Dictionary<string, object>(StringComparer.Ordinal);

            foreach (var property in typeof(TimelineConfig).GetProperties(BindingFlags.Public | BindingFlags.Instance))
            {
                var attribute = property.GetCustomAttribute<TimelineConfigKeyAttribute>(true);

                if (attribute == null)
                {
                    continue;
                }

                var value = property.GetValue(config);

                if (value == null)
                {
                    continue;
                }

                if (value is Enum)
                {
                    value = value.ToString();
                }
                else if (value is DateTimeOffset dateTime)
                {
                    value = dateTime.ToString("o", CultureInfo.InvariantCulture);
                }

                values[attribute.Key] = value;
            }

            return JsonSerializer.Serialize(values);
        }

        /// <summary>
        /// Returns the URL-safe, unpadded base64 representation of the compact JSON.
        /// </summary>
        public static string ToBase64Url(TimelineConfig config)
        {
            var json = ToCompactJson(config);
            var bytes = Encoding.UTF8.GetBytes(json);

            return Convert.ToBase64String(bytes)
                .TrimEnd('=')
                .Replace('+', '-')
                .Replace('/', '_');
        }

        /// <summary>
        /// Returns the complete query parameter carrying the configuration.
        /// </summary>
        public static string ToQueryString(TimelineConfig config)
        {
            return "c=" + ToBase64Url(config);
        }
    }
}
