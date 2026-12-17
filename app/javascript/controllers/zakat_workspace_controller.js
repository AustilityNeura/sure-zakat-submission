import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
	static targets = ["form", "save", "stale", "unfinished"];
	static values = { discard: String };

	changed(event) {
		if (event.target.name === "review[confirmed]") return;
		this.dirty = true;
		this.staleTarget.hidden = false;
		if (this.hasSaveTarget) this.saveTarget.disabled = true;
		this.unfinishedTarget.hidden = true;
	}

	checkEntry(event) {
		const fields = this.formTarget.querySelectorAll(
			"[data-history-date], [data-history-amount], [data-zakat-record-target='date'], [data-zakat-record-target='amount']",
		);
		const pending = [...fields].find((input) => input.value && !input.disabled);
		if (!pending) return;

		event.preventDefault();
		this.unfinishedTarget.hidden = false;
		for (
			let detail = pending.closest("details");
			detail;
			detail = detail.parentElement.closest("details")
		) {
			detail.open = true;
		}
		pending.focus();
	}

	changeDate(event) {
		if (this.dirty && !window.confirm(this.discardValue))
			event.preventDefault();
	}

	openEditor(event) {
		const id = event.currentTarget.hash.slice(1);
		const target = this.element.querySelector(`#${CSS.escape(id)}`);
		if (!target) return;

		event.preventDefault();
		for (
			let detail = target.closest("details");
			detail;
			detail = detail.parentElement.closest("details")
		) {
			detail.open = true;
		}
		target.scrollIntoView({ block: "nearest" });
		target.querySelector("summary")?.focus({ preventScroll: true });
	}

	busy(event) {
		this.focusId =
			event.detail.formSubmission.submitter?.id || document.activeElement?.id;
		this.formTarget.inert = true;
	}

	idle() {
		this.formTarget.inert = false;
	}

	preserveReview(event) {
		if (event.target.getAttribute("target") !== this.element.id) return;
		const openIds = [...this.element.querySelectorAll("details[id][open]")].map(
			(entry) => entry.id,
		);
		const main = this.element.closest("main");
		const scroll = main?.scrollTop;
		const render = event.detail.render;
		event.detail.render = async (stream) => {
			await render(stream);
			for (const id of openIds) {
				const detail = document.getElementById(id);
				if (detail) detail.open = true;
			}
			if (main) main.scrollTop = scroll;
			if (this.focusId)
				document.getElementById(this.focusId)?.focus({ preventScroll: true });
		};
	}
}
