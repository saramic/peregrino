export const STATUS = Object.freeze({
  PENDING: "pending",
  PLAYING: "playing",
  PLAYED: "played",
  SKIPPED: "skipped",
});

// type: "spot" (a spotted ship/plane/antenna, narrated on demand) | "ambient"
// (place/topic narration from the main journey flow, already narrated by the
// time it's enqueued).
export function makeItem(
  candidate,
  {
    type = "spot",
    kind = null,
    position,
    geoTrigger = null,
    summary = null,
  } = {},
) {
  return {
    id: crypto.randomUUID(),
    type,
    kind,
    candidate,
    summary,
    status: STATUS.PENDING,
    position,
    createdAt: Date.now(),
    playedAt: null,
    geoTrigger: {
      lat: geoTrigger?.lat ?? null,
      lng: geoTrigger?.lng ?? null,
      radiusM: geoTrigger?.radiusM ?? null,
    },
  };
}
