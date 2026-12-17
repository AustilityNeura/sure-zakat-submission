import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
	static values = { discard: String };

	allowClose(event) {
		if (
			this.element.querySelector("[name=smart_changed][value='1']") &&
			!window.confirm(this.discardValue)
		) {
			event.preventDefault();
		}
	}

	clear() {
		const frame = this.element.closest("turbo-frame");
		const delay = window.matchMedia("(prefers-reduced-motion: reduce)").matches
			? 0
			: 180;
		window.setTimeout(() => {
			if (frame && this.element.isConnected && !this.element.open)
				frame.replaceChildren();
		}, delay);
	}
}
