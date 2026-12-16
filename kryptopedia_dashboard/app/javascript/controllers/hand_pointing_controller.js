import {Controller} from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["pointer", "neighbor"]

    connect() {
        this.upHand = ["👆", "☝️"][Math.floor(Math.random() * 2)];
        this.update();
    }


    update() {
        const pointer = this.pointerTarget.getBoundingClientRect();
        const checkbox = this.neighborTarget.getBoundingClientRect();
        const sameLine =
            pointer.top < checkbox.bottom && checkbox.top < pointer.bottom;

        this.pointerTarget.textContent = sameLine
            ? "👈"
            : this.upHand;
    }
}
