import {Controller} from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["form", "input"]

    toggle() {
        this.formTarget.classList.toggle("hidden");
    }

    connect() {
        if (this.inputTarget.checked) {
            this.formTarget.classList.add("hidden");
        }
    }
}
