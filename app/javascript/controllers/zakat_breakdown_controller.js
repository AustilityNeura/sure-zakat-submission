import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
	static targets = ["dialog", "trigger"];

	open() {
		this.dialogTarget.showModal();
	}

	closed() {
		this.triggerTarget.focus();
	}

	keepEscapeLocal(event) {
		if (event.key === "Escape") event.stopPropagation();
	}
}
