// Documents the PlaybackStore shape so alternative implementations (a future
// server-backed store, or a decorator that mirrors writes to the server as a
// backup) can be checked against it. Nothing here executes — callers only
// ever import createPlaybackStore() from ./index.

/**
 * @typedef {"pending"|"playing"|"played"|"skipped"} PlaybackStatus
 * @typedef {"spot"|"ambient"} PlaybackItemType
 *
 * @typedef {Object} PlaybackItem
 * @property {string} id
 * @property {PlaybackItemType} type
 * @property {string|null} kind - "ship"|"plane"|"antenna" for type "spot", null for "ambient"
 * @property {object} candidate - raw payload as returned by GET journey/spot
 * @property {string|null} summary - null until narrated on demand
 * @property {PlaybackStatus} status
 * @property {number} position - fractional index; lower plays sooner
 * @property {number} createdAt
 * @property {number|null} playedAt
 * @property {{lat: number|null, lng: number|null, radiusM: number|null}} geoTrigger
 *
 * @typedef {Object} PlaybackStore
 * @property {(candidate: object, opts?: {type?: string, kind?: string, geoTrigger?: object}) => Promise<string>} enqueueNext
 * @property {(candidate: object, opts?: object) => Promise<string>} enqueueEnd
 * @property {() => Promise<PlaybackItem[]>} listPending
 * @property {() => Promise<PlaybackItem[]>} listHistory
 * @property {(id: string) => Promise<PlaybackItem|null>} get
 * @property {(id: string, summary: string) => Promise<void>} setSummary
 * @property {(id: string) => Promise<void>} markPlaying
 * @property {(id: string) => Promise<void>} markPlayed
 * @property {(id: string) => Promise<void>} markSkipped
 * @property {(id: string) => Promise<void>} moveEarlier
 * @property {(id: string) => Promise<void>} moveLater
 * @property {(id: string) => Promise<void>} remove
 */
