// Shared display helpers for spotter candidates (ship/plane/antenna hashes
// from GET journey/spot), used by both the spot shelf and the playback queue.

export const KIND_LABELS = {
  ship: "Ship",
  plane: "Aircraft",
  antenna: "Radio antenna",
};

export function kindLabel(kind) {
  return KIND_LABELS[kind] || kind;
}

export function candidateLabel(candidate) {
  return (
    candidate.name ||
    candidate.callsign ||
    candidate.mmsi ||
    candidate.icao24 ||
    "Unidentified"
  );
}

// Playback queue items are either a spotted ship/plane/antenna or an
// "ambient" place/topic narrative — these read a PlaybackItem directly so
// the queue UI doesn't need to know which shape its candidate payload is.
export function itemKindLabel(item) {
  return item.type === "ambient" ? "Story" : kindLabel(item.kind);
}

export function itemLabel(item) {
  if (item.type === "ambient") {
    return item.candidate.topic || item.candidate.place || "Ambient story";
  }
  return candidateLabel(item.candidate);
}
