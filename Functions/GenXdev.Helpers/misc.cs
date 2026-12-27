using System.Collections.Concurrent;
using FishAudio;
using Microsoft.Extensions.AI;
using NAudio.Wave;

#pragma warning disable MEAI001 // experimental text-to-speech API

namespace GenXdev.Helpers
{
    /// <summary>
    /// Provides static text-to-speech instances backed by the Fish Audio
    /// API and NAudio for audio playback.
    /// </summary>
    public static class Misc
    {
        /// <summary>
        /// Default TTS synthesizer.
        /// </summary>
        public static FishAudioSynthesizer Speech = new();

        /// <summary>
        /// Customizable TTS synthesizer – voice, rate and volume can be
        /// set before speaking.
        /// </summary>
        public static FishAudioSynthesizer SpeechCustomized =
            new();

        /// <summary>
        /// Emergency TTS synthesizer – used by <c>Start-TextToSpeech -Force</c>
        /// to speak urgent text without disturbing the main queue.
        /// </summary>
        public static FishAudioSynthesizer EmergencySpeech =
            new();

        // -- global pause / resume (across all three instances) -------------

        /// <summary>
        /// <c>true</c> after <see cref="PauseAllSpeech"/> is called,
        /// <c>false</c> after <see cref="ResumeAllSpeech"/>.  Used by
        /// <c>InterruptAndSpeak</c> to decide whether to auto-resume.
        /// </summary>
        public static bool IsUserPaused { get; private set; }

        /// <summary>
        /// Pause audio on whichever synthesizer is currently producing
        /// sound.  Safe to call when nothing is playing (no-op).  Sets
        /// <see cref="IsUserPaused"/> so that a subsequent <c>-Force</c>
        /// call won't auto-resume.
        /// </summary>
        public static void PauseAllSpeech()
        {
            Speech.PauseSpeech();
            SpeechCustomized.PauseSpeech();
            EmergencySpeech.PauseSpeech();
            IsUserPaused = true;
        }

        /// <summary>
        /// Resume audio on whichever synthesizer was paused via
        /// <see cref="PauseAllSpeech"/>.  Clears
        /// <see cref="IsUserPaused"/>.
        /// </summary>
        public static void ResumeAllSpeech()
        {
            Speech.ResumeSpeech();
            SpeechCustomized.ResumeSpeech();
            EmergencySpeech.ResumeSpeech();
            IsUserPaused = false;
        }
    }

    // -----------------------------------------------------------------------
    // Audio device metadata
    // -----------------------------------------------------------------------

    /// <summary>
    /// Metadata for a render device that <c>WaveOut</c> can play to.
    /// The <c>Index</c> is the value for
    /// <c>FishAudioSynthesizer.SetAudioDevice</c>.
    /// </summary>
    public class AudioDeviceInfo
    {
        public int Index { get; internal set; }
        public string Name { get; internal set; }
    }

    // -----------------------------------------------------------------------
    // Fish Audio synthesizer wrapper
    // -----------------------------------------------------------------------

    /// <summary>
    /// Wraps Fish Audio and NAudio into an API surface compatible
    /// with the calls used by <c>Start-TextToSpeech</c>,
    /// <c>Stop-TextToSpeech</c> and <c>Get-IsSpeaking</c>.
    /// </summary>
    public class FishAudioSynthesizer : IDisposable
    {
        /// <summary>Lightweight record for queued speech items.</summary>
        private readonly record struct SpeechItem(
            string Text, string Voice, string Rate, string Volume,
            string Model, bool UseCache, int Device);

        private readonly Lock _gate = new();

        // -- queue-based speech --
        private readonly ConcurrentQueue<SpeechItem> _speechQueue = new();
        private readonly SemaphoreSlim _queueSignal = new(0, int.MaxValue);
        private CancellationTokenSource _queueCts;
        private bool _queueActive; // guarded by _gate

        // -- settings / state --
        private string _apiKey;
        private string _model = TextToSpeechSettings.DefaultModel;
        private string _voice; // Fish Audio voice model id
        private string _rate = "+0%";
        private string _volume; // null means the full-scale default gain
        private int _device = -1;
        private bool _useCache = true;
        private CancellationTokenSource _activeCts;
        private WaveOut _currentOutput; // guarded by _gate
        private bool _disposed;

        // -- preload (eliminates API latency between sentences) --
        private WaveOut _preloadedOutput;          // guarded by _gate
        private WaveFileReader _preloadedReader;   // guarded by _gate
        private MemoryStream _preloadedStream;     // guarded by _gate

        /// <summary>True while audio is playing.</summary>
        public bool IsSpeaking
        {
            get
            {
                lock (_gate)
                {
                    return _activeCts != null &&
                        !_activeCts.IsCancellationRequested;
                }
            }
        }

        /// <summary>
        /// String state for backward-compat ("Speaking" / "Ready").
        /// </summary>
        public string State => IsSpeaking ? "Speaking" : "Ready";

        // -- configuration setters ------------------------------------------

        public void SetApiKey(string apiKey)
        {
            lock (_gate) { _apiKey = apiKey; }
        }

        public void SetModel(string model)
        {
            lock (_gate)
            {
                _model = string.IsNullOrWhiteSpace(model)
                    ? TextToSpeechSettings.DefaultModel
                    : model;
            }
        }

        /// <summary>
        /// Sets the Fish Audio voice model id.  <c>null</c> uses the
        /// Fish Audio default voice.
        /// </summary>
        public void SetVoiceId(string voiceId)
        {
            lock (_gate)
            {
                _voice = string.IsNullOrWhiteSpace(voiceId)
                    ? null
                    : voiceId;
            }
        }

        public void SetRate(string rate)
        {
            lock (_gate)
            {
                _rate = string.IsNullOrWhiteSpace(rate) ? "+0%" : rate;
            }
        }

        /// <summary>
        /// Sets the relative volume.  <c>null</c> uses the full-scale
        /// default gain; <c>'+0%'</c> is the same level.
        /// </summary>
        public void SetVolume(string volume)
        {
            lock (_gate)
            {
                _volume = string.IsNullOrWhiteSpace(volume) ? null : volume;
            }
        }

        public void SetCacheEnabled(bool enabled)
        {
            lock (_gate) { _useCache = enabled; }
        }

        /// <summary>
        /// Sets the render device to play on.  <c>-1</c> is the
        /// standard output device.
        /// </summary>
        public void SetAudioDevice(int device)
        {
            lock (_gate) { _device = device; }
        }

        /// <summary>
        /// Copies voice/prosody/device settings to another synthesizer.
        /// </summary>
        public void CopySettingsTo(FishAudioSynthesizer other)
        {
            string apiKey, model, voice, rate, volume;
            bool useCache;
            int dev;
            lock (_gate)
            {
                apiKey = _apiKey;
                model = _model;
                voice = _voice;
                rate = _rate;
                volume = _volume;
                useCache = _useCache;
                dev = _device;
            }
            other.SetApiKey(apiKey);
            other.SetModel(model);
            other.SetVoiceId(voice);
            other.SetRate(rate);
            other.SetVolume(volume);
            other.SetCacheEnabled(useCache);
            other.SetAudioDevice(dev);
        }

        // -- audio devices --------------------------------------------------

        /// <summary>
        /// Returns all render devices that can be played to, in
        /// <c>WaveOut</c> device-number order.
        /// </summary>
        public static List<AudioDeviceInfo> GetInstalledAudioDevices()
        {
            var devices = new List<AudioDeviceInfo>();
            for (var index = 0; index < WaveOut.DeviceCount; index++)
            {
                devices.Add(new AudioDeviceInfo
                {
                    Index = index,
                    Name = WaveOut.GetCapabilities(index).ProductName
                });
            }
            return devices;
        }

        // -- text splitting -----------------------------------------------

        /// <summary>
        /// Splits text on sentence boundaries (., !, ?) and line-breaks,
        /// trims each chunk, and discards empty ones.  This keeps playback
        /// responsive and cancellable.
        /// </summary>
        public static IEnumerable<string> SplitText(string text)
        {
            if (string.IsNullOrWhiteSpace(text))
                yield break;

            var chunks = System.Text.RegularExpressions.Regex.Split(
                text, @"(?<=[.!?])\s+|\r?\n");

            foreach (var chunk in chunks)
            {
                var trimmed = chunk.Trim();
                if (trimmed.Length > 0)
                    yield return trimmed;
            }
        }

        // -- speak (synchronous) --------------------------------------------

        /// <summary>
        /// Speak with configured voice/prosody.  Blocks until playback
        /// finishes.  The input text is split on sentence boundaries
        /// for responsiveness.
        /// </summary>
        public void Speak(string text)
        {
            foreach (var chunk in SplitText(text))
                SpeakInternal(chunk, wait: true);
        }

        // -- speak (asynchronous / fire-and-forget) -------------------------

        /// <summary>
        /// Speak on a background thread.  Returns immediately.
        /// </summary>
        public void SpeakAsync(string text)
        {
            string voice, rate, volume, model;
            bool useCache;
            int device;
            CancellationToken token;
            lock (_gate)
            {
                if (_disposed)
                    throw new ObjectDisposedException(
                        nameof(FishAudioSynthesizer));

                voice = _voice;
                rate = _rate;
                volume = _volume;
                model = _model;
                useCache = _useCache;
                device = _device;

                _activeCts?.Cancel();
                _activeCts?.Dispose();
                _activeCts = new CancellationTokenSource();
                token = _activeCts.Token;
            }

            _ = Task.Run(async () =>
            {
                try
                {
                    await SpeakCoreAsync(text, voice, rate, volume,
                        model, useCache, device, wait: false, token);
                }
                catch (OperationCanceledException) { }
                catch (Exception exception)
                {
                    ReportSynthesisError(exception);
                }
                finally
                {
                    lock (_gate)
                    {
                        if (_activeCts != null &&
                            _activeCts.Token == token)
                        {
                            _activeCts.Dispose();
                            _activeCts = null;
                        }
                    }
                }
            }, token);
        }

        // -- speak (queued) -------------------------------------------------

        /// <summary>
        /// Enqueue text to speak after any currently-playing speech
        /// finishes.  Multiple calls queue up sequentially without
        /// cancelling each other.  A single background processor drains
        /// the queue so that <see cref="SpeakAsyncCancelAll"/> can
        /// atomically clear it.
        /// </summary>
        public void SpeakAsyncQueued(string text)
        {
            string voice, rate, volume, model;
            bool useCache;
            int device;
            lock (_gate)
            {
                if (_disposed)
                    throw new ObjectDisposedException(
                        nameof(FishAudioSynthesizer));
                voice = _voice;
                rate = _rate;
                volume = _volume;
                model = _model;
                useCache = _useCache;
                device = _device;
            }

            int count = 0;
            foreach (var chunk in SplitText(text))
            {
                _speechQueue.Enqueue(
                    new SpeechItem(chunk, voice, rate, volume, model,
                        useCache, device));
                count++;
            }

            if (count > 0)
            {
                // One signal is enough — the processor drains all items
                // in its inner while (TryDequeue) loop once woken.
                _queueSignal.Release();
                EnsureQueueProcessor();
            }
        }

        /// <summary>
        /// Starts the single background queue processor if it isn't
        /// already running.  Caller must NOT hold <c>_gate</c>.
        /// </summary>
        private void EnsureQueueProcessor()
        {
            lock (_gate)
            {
                if (_queueActive || _disposed)
                    return;

                _queueActive = true;
                _queueCts = new CancellationTokenSource();
                var myCts = _queueCts;        // capture for finally check
                var token = _queueCts.Token;

                _ = Task.Run(() => ProcessQueueAsync(token, myCts));
            }
        }

        /// <summary>
        /// Single background loop that drains <c>_speechQueue</c>.
        /// While one sentence plays, the next is pre-synthesized in
        /// the background: played and immediately paused so that
        /// Resuming it has zero API latency.
        /// </summary>
        private async Task ProcessQueueAsync(
            CancellationToken token, CancellationTokenSource myCts)
        {
            try
            {
                while (!token.IsCancellationRequested)
                {
                    await _queueSignal.WaitAsync(token);

                    while (_speechQueue.TryDequeue(out var item))
                    {
                        if (token.IsCancellationRequested)
                            break;

                        using var cts = CancellationTokenSource
                            .CreateLinkedTokenSource(token);
                        lock (_gate)
                        {
                            _activeCts?.Dispose();
                            _activeCts = cts;
                        }

                        Task nextPreload = null;

                        try
                        {
                            // Take ownership of any preloaded
                            // (paused) audio from previous iteration
                            WaveOut preOut;
                            WaveFileReader preRdr;
                            MemoryStream preStm;
                            lock (_gate)
                            {
                                preOut = _preloadedOutput;
                                preRdr = _preloadedReader;
                                preStm = _preloadedStream;
                                _preloadedOutput = null;
                                _preloadedReader = null;
                                _preloadedStream = null;
                            }

                            // -- preload the NEXT item while we play
                            //    the current one -----------------------
                            if (_speechQueue.TryPeek(out var nextItem))
                                nextPreload = PreloadAsync(nextItem, cts.Token);

                            if (preOut != null)
                            {
                                // Resume — instant, no API latency
                                PlayPreloaded(preOut, preRdr, preStm,
                                    cts.Token);
                            }
                            else
                            {
                                await SpeakCoreAsync(
                                    item.Text, item.Voice, item.Rate,
                                    item.Volume, item.Model, item.UseCache,
                                    item.Device, wait: true, cts.Token);
                            }
                        }
                        catch (OperationCanceledException) { }
                        catch (Exception exception)
                        {
                            ReportSynthesisError(exception);
                        }
                        finally
                        {
                            lock (_gate)
                            {
                                _activeCts?.Dispose();
                                _activeCts = null;
                            }
                        }

                        if (nextPreload != null)
                        {
                            try { await nextPreload; } catch { }
                        }
                    }
                }
            }
            catch (OperationCanceledException) { }
            finally
            {
                lock (_gate)
                {
                    if (_queueCts == myCts)
                    {
                        _queueActive = false;
                        _queueCts?.Dispose();
                        _queueCts = null;
                    }
                }
            }
        }

        /// <summary>
        /// Synthesizes one queued sentence and prepares it as a paused
        /// <c>WaveOut</c>, ready to resume without API latency.
        /// </summary>
        private async Task PreloadAsync(
            SpeechItem item, CancellationToken token)
        {
            try
            {
                var audio = await SynthesizeAsync(
                    item.Text, item.Model, item.Voice, item.Rate,
                    item.Volume, "wav", item.UseCache, token)
                    .ConfigureAwait(false);

                var stream = new MemoryStream(audio);
                var reader = new WaveFileReader(stream);
                var output = new WaveOut { DeviceNumber = item.Device };

                try
                {
                    output.Init(reader);
                    output.Play();
                    output.Pause(); // buffered, ready to resume
                }
                catch
                {
                    output.Dispose();
                    reader.Dispose();
                    stream.Dispose();
                    throw;
                }

                var stored = false;
                lock (_gate)
                {
                    // Do not leave a stale preload behind after a stop
                    if (!token.IsCancellationRequested)
                    {
                        DisposePreloaded(); // discard stale
                        _preloadedOutput = output;
                        _preloadedReader = reader;
                        _preloadedStream = stream;
                        stored = true;
                    }
                }

                if (!stored)
                {
                    output.Dispose();
                    reader.Dispose();
                    stream.Dispose();
                }
            }
            catch (OperationCanceledException) { }
            catch { }
        }

        /// <summary>Resume a preloaded (paused) output and wait for it.</summary>
        private void PlayPreloaded(
            WaveOut output, WaveFileReader reader,
            MemoryStream stream, CancellationToken token)
        {
            lock (_gate) { _currentOutput = output; }
            try
            {
                var stopped = new ManualResetEventSlim(false);
                output.PlaybackStopped += (_, _) => stopped.Set();
                output.Play();

                while (output.PlaybackState == PlaybackState.Playing &&
                       !token.IsCancellationRequested)
                    Thread.Sleep(50);

                if (token.IsCancellationRequested)
                    output.Stop();

                stopped.Wait(TimeSpan.FromSeconds(60), token);
            }
            finally
            {
                lock (_gate) { _currentOutput = null; }
                try { output.Dispose(); } catch { }
                try { reader.Dispose(); } catch { }
                try { stream.Dispose(); } catch { }
            }
        }

        /// <summary>Cleanup stale preload. Call under <c>_gate</c>.</summary>
        private void DisposePreloaded()
        {
            if (_preloadedOutput != null)
            {
                try { _preloadedOutput.Dispose(); } catch { }
                _preloadedOutput = null;
            }
            if (_preloadedReader != null)
            {
                try { _preloadedReader.Dispose(); } catch { }
                _preloadedReader = null;
            }
            if (_preloadedStream != null)
            {
                try { _preloadedStream.Dispose(); } catch { }
                _preloadedStream = null;
            }
        }

        // -- pause / resume -------------------------------------------------

        /// <summary>Pause the currently playing audio, if any.</summary>
        public void PauseSpeech()
        {
            lock (_gate)
            {
                _currentOutput?.Pause();
            }
        }

        /// <summary>Resume previously paused audio, if any.</summary>
        public void ResumeSpeech()
        {
            lock (_gate)
            {
                _currentOutput?.Play();
            }
        }

        // -- cancel / clear -------------------------------------------------

        /// <summary>
        /// Cancel the currently-playing item (if any), immediately stop
        /// audio output, and atomically clear the internal queue and stop
        /// the background processor.
        /// </summary>
        public void StopAndClear()
        {
            CancellationTokenSource capturedQueueCts;
            lock (_gate)
            {
                _activeCts?.Cancel();
                // Stop NAudio playback immediately — don't wait for the
                // token-polling loop in PlaySync.
                _currentOutput?.Stop();
                capturedQueueCts = DrainAndStopQueue();
            }

            capturedQueueCts?.Cancel();
            capturedQueueCts?.Dispose();
        }

        /// <summary>
        /// Cancel all active and queued speech.  Atomically clears the
        /// internal queue, cancels the active item, and stops the
        /// background processor.
        /// </summary>
        public void SpeakAsyncCancelAll() => StopAndClear();

        /// <summary>
        /// Pauses any currently playing speech on this instance, speaks
        /// <paramref name="text"/> on a <b>separate emergency instance</b>
        /// (blocking), then resumes the paused speech.  The internal
        /// queue on this instance is left completely untouched.
        /// </summary>
        public void InterruptAndSpeak(string text)
        {
            // If the user manually paused (Suspend-TextToSpeech),
            // don't auto-resume after the forced speech — respect
            // the user's explicit pause.
            bool wasUserPaused = Misc.IsUserPaused;

            // 1. Pause any audio currently playing on this instance
            //    (unless the user already paused everything).
            if (!wasUserPaused)
                PauseSpeech();

            // Let the pause settle before using the audio device.
            System.Threading.Thread.Sleep(1000);

            try
            {
                // 2. Copy voice/prosody settings to the emergency
                //    synthesizer — it is a completely independent
                //    instance so the main queue keeps running.
                CopySettingsTo(Misc.EmergencySpeech);

                // 3. Speak the forced text synchronously on the
                //    emergency instance (blocking).
                Misc.EmergencySpeech.Speak(text);
            }
            finally
            {
                // 4. Brief silence so the interjection is clearly
                //    separated from the resumed speech.
                System.Threading.Thread.Sleep(2000);

                // 5. Resume whatever was paused — BUT only if we
                //    paused it.  If the user paused manually, stay
                //    paused so they can Resume-TextToSpeech later.
                if (!wasUserPaused)
                    ResumeSpeech();
            }
        }

        // -- helpers --------------------------------------------------------

        /// <summary>
        /// Drains <c>_speechQueue</c>, sets <c>_queueActive=false</c>,
        /// nulls <c>_queueCts</c>.  MUST be called under <c>_gate</c>.
        /// Returns the old <c>_queueCts</c> so the caller can cancel
        /// and dispose it OUTSIDE the lock.
        /// </summary>
        private CancellationTokenSource DrainAndStopQueue()
        {
            _speechQueue.Clear();
            var old = _queueCts;
            _queueActive = false;
            _queueCts = null;
            DisposePreloaded();
            return old;
        }

        /// <summary>
        /// Reports a background synthesis error to standard error.
        /// </summary>
        private static void ReportSynthesisError(Exception exception)
        {
            try
            {
                System.Console.Error.WriteLine(
                    "Speech synthesis failed: " + exception.Message);
            }
            catch
            {
            }
        }

        // -- internals ------------------------------------------------------

        private void SpeakInternal(string text, bool wait)
        {
            string voice, rate, volume, model;
            bool useCache;
            int device;
            CancellationToken token;
            lock (_gate)
            {
                if (_disposed)
                    throw new ObjectDisposedException(
                        nameof(FishAudioSynthesizer));

                voice = _voice;
                rate = _rate;
                volume = _volume;
                model = _model;
                useCache = _useCache;
                device = _device;

                _activeCts?.Cancel();
                _activeCts?.Dispose();
                _activeCts = new CancellationTokenSource();
                token = _activeCts.Token;
            }

            try
            {
                SpeakCoreAsync(text, voice, rate, volume,
                    model, useCache, device, wait, token)
                    .GetAwaiter().GetResult();
            }
            catch (OperationCanceledException) { }
            finally
            {
                lock (_gate)
                {
                    if (_activeCts != null &&
                        _activeCts.Token == token)
                    {
                        _activeCts.Dispose();
                        _activeCts = null;
                    }
                }
            }
        }

        private async Task SpeakCoreAsync(
            string text, string voice, string rate,
            string volume, string model, bool useCache, int device,
            bool wait, CancellationToken token)
        {
            var audio = await SynthesizeAsync(
                text, model, voice, rate, volume, "wav", useCache, token)
                .ConfigureAwait(false);

            if (token.IsCancellationRequested)
                return;

            PlayAudioStream(audio, token, wait, device);
        }

        /// <summary>
        /// Synthesizes text to audio bytes, using the cache when enabled.
        /// </summary>
        private async Task<byte[]> SynthesizeAsync(
            string text, string model, string voiceId, string rate,
            string volume, string format, bool useCache,
            CancellationToken token)
        {
            string apiKey;
            lock (_gate) { apiKey = _apiKey; }

            using var client = TextToSpeechSettings.CreateClient(apiKey);

            return await SynthesizeAsync(
                client, text, model, voiceId, rate, volume, format,
                useCache, token).ConfigureAwait(false);
        }

        /// <summary>
        /// Synthesizes text with an existing client, using the cache when
        /// enabled.
        /// </summary>
        private static async Task<byte[]> SynthesizeAsync(
            FishAudioClient client, string text, string model,
            string voiceId, string rate, string volume, string format,
            bool useCache, CancellationToken token)
        {
            var modelId = string.IsNullOrWhiteSpace(model)
                ? TextToSpeechSettings.DefaultModel
                : model.Trim();

            var audioFormat = (format ?? string.Empty).Trim()
                .TrimStart('.').ToLowerInvariant();

            var referenceId = string.IsNullOrWhiteSpace(voiceId)
                ? null
                : voiceId.Trim();

            var speed = TextToSpeechSettings.ToSpeed(rate) ?? 1f;
            var volumeDb = TextToSpeechSettings.ResolveVolumeDb(volume);
            var isFreeModel = TextToSpeechSettings.IsFreeModel(modelId);

            if (isFreeModel && (speed != 1f || !string.IsNullOrWhiteSpace(volume)))
                throw new ArgumentException(
                    "Fish Audio model '" + modelId + "' only supports the " +
                    "default rate and volume. Use 's3-pro' or 's2.1-pro' " +
                    "for custom -Rate or -Volume settings.");

            float? effectiveSpeed = isFreeModel ? null : speed;
            float? effectiveVolumeDb = isFreeModel ? null : volumeDb;

            var cacheKey = TextToSpeechAudioCache.BuildKey(
                modelId, referenceId, effectiveSpeed, effectiveVolumeDb,
                audioFormat, text);

            if (useCache && TextToSpeechAudioCache.TryGet(
                cacheKey, audioFormat, out var cached))
            {
                return cached;
            }

            var options = new TextToSpeechOptions
            {
                ModelId = modelId,
                AudioFormat = audioFormat
            };

            if (!isFreeModel)
            {
                options.Speed = speed;
                options.Volume = volumeDb;
            }

            if (referenceId != null)
                options.VoiceId = referenceId;

            var response = await ((ITextToSpeechClient)client)
                .GetAudioAsync(text, options, token)
                .ConfigureAwait(false);

            var content = response?.Contents?
                .OfType<DataContent>().FirstOrDefault();

            if (content == null || content.Data.Length == 0)
                throw new InvalidOperationException(
                    "Fish Audio returned no audio data.");

            var audio = content.Data.ToArray();

            if (useCache)
                TextToSpeechAudioCache.Put(cacheKey, audioFormat, audio);

            return audio;
        }

        /// <summary>
        /// Synthesizes text and writes it to a .wav or .mp3 file.
        /// </summary>
        public static void SynthesizeToFile(
            string apiKey, string model, string voiceId, string rate,
            string volume, string format, string text, string filePath,
            bool useCache)
        {
            using var client = TextToSpeechSettings.CreateClient(apiKey);

            var audio = SynthesizeAsync(
                client, text, model, voiceId, rate, volume, format,
                useCache, CancellationToken.None).GetAwaiter().GetResult();

            File.WriteAllBytes(filePath, audio);
        }

        private void PlayAudioStream(
            byte[] audio, CancellationToken token, bool wait, int device)
        {
            var stream = new MemoryStream(audio);
            var reader = new WaveFileReader(stream);
            var output = new WaveOut { DeviceNumber = device };

            try
            {
                output.Init(reader);
            }
            catch
            {
                output.Dispose();
                reader.Dispose();
                stream.Dispose();
                throw;
            }

            if (wait)
                PlaySync(output, reader, stream, token);
            else
                PlayAsync(output, reader, stream, token);
        }

        private void PlaySync(
            WaveOut output, WaveFileReader reader,
            MemoryStream stream, CancellationToken token)
        {
            // Track the output so PauseSpeech/ResumeSpeech can control it.
            lock (_gate) { _currentOutput = output; }

            try
            {
                var stopped = new ManualResetEventSlim(false);
                output.PlaybackStopped += (_, _) => stopped.Set();
                output.Play();

                while (output.PlaybackState == PlaybackState.Playing &&
                       !token.IsCancellationRequested)
                {
                    Thread.Sleep(50);
                }

                if (token.IsCancellationRequested)
                    output.Stop();

                // Wait for PlaybackStopped with generous timeout
                stopped.Wait(TimeSpan.FromSeconds(60), token);
            }
            finally
            {
                lock (_gate) { _currentOutput = null; }
                try { output.Dispose(); } catch { }
                try { reader.Dispose(); } catch { }
                try { stream.Dispose(); } catch { }
            }
        }

        private void PlayAsync(
            WaveOut output, WaveFileReader reader,
            MemoryStream stream, CancellationToken token)
        {
            // Track the output so PauseSpeech/ResumeSpeech can control it.
            lock (_gate) { _currentOutput = output; }

            // NO using blocks — cleanup on PlaybackStopped or cancel
            var capturedOutput = output;
            var capturedReader = reader;
            var capturedStream = stream;

            var ctr = token.Register(() =>
            {
                try { capturedOutput.Stop(); } catch { }
            });

            capturedOutput.PlaybackStopped += (_, _) =>
            {
                ctr.Dispose();
                try { capturedOutput.Dispose(); } catch { }
                try { capturedReader.Dispose(); } catch { }
                try { capturedStream.Dispose(); } catch { }
                lock (_gate) { _currentOutput = null; }
            };

            capturedOutput.Play();
        }

        // -- IDisposable ----------------------------------------------------

        public void Dispose()
        {
            CancellationTokenSource capturedQueueCts;
            lock (_gate)
            {
                if (_disposed) return;
                _disposed = true;

                _activeCts?.Cancel();
                capturedQueueCts = DrainAndStopQueue();
            }

            capturedQueueCts?.Cancel();

            _activeCts?.Dispose();
            _activeCts = null;
            capturedQueueCts?.Dispose();
            _queueSignal.Dispose();
        }
    }
}
