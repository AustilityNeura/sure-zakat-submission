import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
	static targets = ["heading", "changed", "share"];

	connect() {
		if (this.element.closest("dialog")?.open) this.headingTarget.focus();
	}

	changed(event) {
		if (event.target.name !== "review[confirmed]")
			this.changedTarget.value = "1";
	}

	ownershipChanged(event) {
		const shared = event.target.value === "shared";
		this.shareTarget.hidden = !shared;
		this.shareTarget.disabled = !shared;
	}

	changeDate(event) {
		if (
			this.changedTarget.value === "1" &&
			!window.confirm(
				this.element.closest("dialog").dataset.zakatSmartDialogDiscardValue,
			)
		) {
			event.preventDefault();
		}
	}
}
