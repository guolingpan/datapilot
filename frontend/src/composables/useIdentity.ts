/**
 * Browser identity composable.
 * Generates and persists a unique user ID (anonymous UUID) in localStorage.
 * Used for cross-session memory retrieval and user tracking without login.
 */

const STORAGE_KEY = 'nl2sql_user_id'

/**
 * Get or create a unique user ID for this browser.
 * Uses crypto.randomUUID() to generate RFC4122 UUIDs.
 *
 * @returns The user ID (UUID string)
 */
export function getOrCreateUserId(): string {
  let uid = localStorage.getItem(STORAGE_KEY)
  if (!uid) {
    // crypto.randomUUID() is supported in all modern browsers
    uid = crypto.randomUUID()
    localStorage.setItem(STORAGE_KEY, uid)
  }
  return uid
}

/**
 * Forget the stored user ID (for testing or logout).
 */
export function clearUserId(): void {
  localStorage.removeItem(STORAGE_KEY)
}

/**
 * Check if a user ID is already stored.
 *
 * @returns True if user ID exists in localStorage
 */
export function hasUserId(): boolean {
  return localStorage.getItem(STORAGE_KEY) !== null
}
