const AVAILABLE_EVENT = "recording-studio-pwa:install-available"
const CLEARED_EVENT = "recording-studio-pwa:install-cleared"

export function recordingStudioPwa() {
  const root = typeof window === "undefined" ? globalThis : window
  root.RecordingStudioPwa = root.RecordingStudioPwa || {}
  return root.RecordingStudioPwa
}

export function captureInstallPrompt(event) {
  if (event && typeof event.preventDefault === "function") event.preventDefault()
  recordingStudioPwa().deferredPrompt = event
  dispatch(AVAILABLE_EVENT)
}

export function clearInstallPrompt() {
  recordingStudioPwa().deferredPrompt = null
  dispatch(CLEARED_EVENT)
}

export function listenForInstallPrompt() {
  const store = recordingStudioPwa()
  if (store.installPromptListening) return

  store.installPromptListening = true
  window.addEventListener("beforeinstallprompt", captureInstallPrompt)
  window.addEventListener("appinstalled", clearInstallPrompt)
}

export function deferredInstallPrompt() {
  return recordingStudioPwa().deferredPrompt || null
}

export function consumeDeferredInstallPrompt() {
  const event = deferredInstallPrompt()
  if (!event) return null

  recordingStudioPwa().deferredPrompt = null
  return event
}

export function canNavigatorInstall(nav = navigator) {
  return typeof nav?.install === "function"
}

export function nativeInstallAvailable(nav = navigator) {
  return Boolean(deferredInstallPrompt()) || canNavigatorInstall(nav)
}

function dispatch(name) {
  if (typeof window === "undefined" || typeof window.dispatchEvent !== "function") return

  window.dispatchEvent(new Event(name))
}

listenForInstallPrompt()
