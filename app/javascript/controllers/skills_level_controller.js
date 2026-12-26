import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ['switch', 'label']
    static values = { translations: Array }

    displayLevelLabel() {
        this.labelTarget.textContent = this.translationsValue[this.switchTarget.value]
    }
}
