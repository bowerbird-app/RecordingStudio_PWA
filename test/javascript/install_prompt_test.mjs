import assert from "node:assert/strict"
import { EventEmitter } from "node:events"

class FakeEvent {
  constructor(type = "beforeinstallprompt") {
    this.type = type
    this.defaultPrevented = false
    this.prompted = false
  }

  preventDefault() {
    this.defaultPrevented = true
  }

  prompt() {
    this.prompted = true
  }
}

class FakeWindow {
  constructor() {
    this.emitter = new EventEmitter()
    this.listenerCounts = {}
    this.RecordingStudioPwa = undefined
  }

  addEventListener(type, fn) {
    this.listenerCounts[type] = (this.listenerCounts[type] || 0) + 1
    this.emitter.on(type, fn)
  }

  removeEventListener(type, fn) {
    this.emitter.off(type, fn)
  }

  dispatchEvent(event) {
    this.emitter.emit(event.type, event)
    return true
  }

  fire(type, event) {
    this.emitter.emit(type, event)
  }
}

const window = new FakeWindow()
globalThis.window = window

const {
  listenForInstallPrompt,
  deferredInstallPrompt,
  consumeDeferredInstallPrompt,
  clearInstallPrompt,
  canNavigatorInstall,
  nativeInstallAvailable,
  recordingStudioPwa
} = await import("../../app/javascript/recording_studio_pwa/install_prompt.js")

assert.equal(window.listenerCounts.beforeinstallprompt, 1, "module load registers one beforeinstallprompt listener")
assert.equal(window.listenerCounts.appinstalled, 1, "module load registers one appinstalled listener")

listenForInstallPrompt()
listenForInstallPrompt()
assert.equal(window.listenerCounts.beforeinstallprompt, 1, "Turbo revisits must not add a second listener")

const first = new FakeEvent()
window.fire("beforeinstallprompt", first)
assert.equal(first.defaultPrevented, true)
assert.equal(deferredInstallPrompt(), first)
assert.equal(recordingStudioPwa().deferredPrompt, first)
assert.equal(nativeInstallAvailable(), true)

const second = new FakeEvent()
window.fire("beforeinstallprompt", second)
assert.equal(deferredInstallPrompt(), second)

const consumed = consumeDeferredInstallPrompt()
assert.equal(consumed, second)
assert.equal(deferredInstallPrompt(), null)
consumed.prompt()
assert.equal(consumed.prompted, true)

const third = new FakeEvent()
window.fire("beforeinstallprompt", third)
assert.equal(deferredInstallPrompt(), third)
window.fire("appinstalled", new FakeEvent("appinstalled"))
assert.equal(deferredInstallPrompt(), null)

clearInstallPrompt()
assert.equal(deferredInstallPrompt(), null)

assert.equal(canNavigatorInstall({}), false)
assert.equal(canNavigatorInstall({ install: async () => {} }), true)
assert.equal(nativeInstallAvailable({ install: async () => {} }), true)

console.log("ok")
