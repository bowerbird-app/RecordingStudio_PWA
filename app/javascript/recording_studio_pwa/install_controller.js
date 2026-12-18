import { Controller } from "@hotwired/stimulus"
import {
  listenForInstallPrompt,
  deferredInstallPrompt,
  consumeDeferredInstallPrompt,
  clearInstallPrompt,
  canNavigatorInstall,
  nativeInstallAvailable
} from "recording_studio_pwa/install_prompt"

const AVAILABLE_EVENT = "recording-studio-pwa:install-available"

export default class extends Controller {
  static targets = ["install", "installed"]

  connect() {
    listenForInstallPrompt()
    this.revealIfAvailable = () => this.sync()
    this.markInstalled = () => this.showInstalled()

    if (this.standalone()) {
      this.showInstalled()
      return
    }

    window.addEventListener(AVAILABLE_EVENT, this.revealIfAvailable)
    window.addEventListener("appinstalled", this.markInstalled)
    this.sync()
  }

  disconnect() {
    window.removeEventListener(AVAILABLE_EVENT, this.revealIfAvailable)
    window.removeEventListener("appinstalled", this.markInstalled)
  }

  sync() {
    if (this.standalone()) {
      this.showInstalled()
      return
    }

    if (nativeInstallAvailable()) {
      this.installTarget.hidden = false
      return
    }

    this.installTarget.hidden = true
    if (this.lacksInstallPrompt()) {
      requestAnimationFrame(() => this.openDevice(this.deviceKey()))
    }
  }

  install() {
    const promptEvent = consumeDeferredInstallPrompt()
    if (promptEvent) {
      this.installTarget.hidden = true
      promptEvent.prompt()
      return
    }

    if (!canNavigatorInstall()) return

    Promise.resolve(navigator.install()).catch(() => {})
  }

  showInstalled() {
    clearInstallPrompt()
    this.installTarget.hidden = true
    this.installedTarget.hidden = false
  }

  openDevice(device) {
    const trigger = this.element.querySelector(`[aria-controls="${device}-content"]`)
    if (!trigger || trigger.getAttribute("aria-expanded") === "true") return

    trigger.click()
  }

  standalone() {
    const displayMode = window.matchMedia("(display-mode: standalone)").matches
    return displayMode || window.navigator.standalone === true
  }

  lacksInstallPrompt() {
    if (nativeInstallAvailable()) return false
    if (this.ios()) return true

    const agent = navigator.userAgent || ""
    if (/Firefox/i.test(agent)) return true

    return /Safari/i.test(agent) && !/Chrome|Chromium|Edg|OPR|Android/i.test(agent)
  }

  deviceKey() {
    if (this.ios()) return "iphone"
    if (/Android/i.test(navigator.userAgent || "")) return "android"
    if (/Mac/i.test(navigator.userAgent || "")) return "mac"

    return "pc"
  }

  ios() {
    const agent = navigator.userAgent || ""
    if (/iPad|iPhone|iPod/.test(agent)) return true

    return navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1
  }
}
