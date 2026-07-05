// Shared text-to-speech mechanics (Web Speech API), used by both the ambient
// journey narration and the playback queue so voice selection/caching isn't
// duplicated between them.

const PREFERRED_VOICE_NAMES = ["Catherine", "Google English (Australia)"];

// Safari loads voices asynchronously — getVoices() returns [] until
// voiceschanged fires, so callers should re-cache via onChange once ready.
export function loadVoices(onChange) {
  const synth = window.speechSynthesis;
  if (!synth) return [];
  synth.addEventListener?.("voiceschanged", () =>
    onChange?.(synth.getVoices()),
  );
  return synth.getVoices();
}

export function pickVoice(voices) {
  return (
    PREFERRED_VOICE_NAMES.map((name) =>
      voices.find((voice) => voice.name === name),
    ).find(Boolean) ??
    voices.find((voice) => voice.lang === "en-AU") ??
    null
  );
}

export function speak(
  text,
  {
    cachedVoices = [],
    rate = 1.0,
    pitch = 1.0,
    volume = 1.0,
    onend,
    onerror,
  } = {},
) {
  const synth = window.speechSynthesis;
  try {
    const utterance = new SpeechSynthesisUtterance(text);
    const live = synth.getVoices();
    const voice = pickVoice(live.length ? live : cachedVoices);
    if (voice) utterance.voice = voice;
    utterance.rate = rate;
    utterance.pitch = pitch;
    utterance.volume = volume;
    if (onend) utterance.addEventListener("end", onend);
    if (onerror) utterance.addEventListener("error", onerror);
    synth.speak(utterance);
  } catch {
    onerror?.();
  }
}
