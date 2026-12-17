import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
	static targets = ["frame"];

	open(event) {
		if (
			event.button !== 0 ||
			event.metaKey ||
			event.ctrlKey ||
			event.shiftKey ||
			event.altKey
		)
			return;
		event.preventDefault();
		event.currentTarget.focus();
		const url = new URL(event.currentTarget.href);
		url.searchParams.set("flow", "smart");
		if (this.frameTarget.src === url.href) this.frameTarget.reload();
		else this.frameTarget.src = url.href;
	}
}
