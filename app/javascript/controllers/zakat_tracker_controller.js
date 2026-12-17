import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
	static targets = ["dialog", "query", "status", "row", "empty"];

	open(event) {
		event.currentTarget.focus({ preventScroll: true });
		this.queryTarget.value = "";
		this.statusTarget.value = event.params.filter || "all";
		this.filter();
		this.dialogTarget.showModal();
	}

	filter() {
		const query = this.#normalize(this.queryTarget.value.trim());
		const status = this.statusTarget.value;
		let hasMatches = false;

		for (const row of this.rowTargets) {
			const matches =
				(status === "all" || row.dataset.status === status) &&
				this.#normalize(row.dataset.search).includes(query);
			row.hidden = !matches;
			hasMatches ||= matches;
		}
		this.emptyTarget.hidden = hasMatches;
	}

	#normalize(value) {
		return value.normalize("NFKD").replace(/\p{M}/gu, "").toLocaleLowerCase();
	}
}
