import {Controller} from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["reveal", "hide", "input"]

    toggle() {
        this.revealTarget.classList.toggle("hidden");
        this.hideTarget.classList.toggle("hidden");
    }

    connect() {
        if (this.inputTarget.checked) {
            this.hideTarget.classList.add("hidden");
        } else {
            this.revealTarget.classList.add("hidden");
        }
    }
}
