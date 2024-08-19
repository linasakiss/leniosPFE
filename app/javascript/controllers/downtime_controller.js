import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["counter", "durationField", "downtimeIssueSelect", "downtimeCategory", "user", "submitButton"];

  connect() {
    this.startTime = null;
    this.interval = null;
    const initialDuration = this.data.get("initialDuration") || 0;
    this.startCounter(initialDuration);
    this.fetchDowntimeIssues({ target: { value: null } });
    this.validateForm();
    window.addEventListener("beforeunload", this.clearInterval.bind(this));
    this.downtimeIssueSelectTarget.addEventListener("change", this.validateForm.bind(this));
    this.userTarget.addEventListener("change", this.validateForm.bind(this));
    this.placeholderText = document.querySelector('[data-downtime-issue-placeholder]').dataset.downtimeIssuePlaceholder;
  }

  disconnect() {
    this.clearInterval();
  }

  fetchDowntimeIssues(event) {
    const categoryId = event.target.value;
  
    let url = '/downtime_issues';
    if (categoryId) {
      url += `?category_id=${categoryId}`;
    } else {
      url += `?exclude_configs=true`;
    }
  
    fetch(url, { headers: { Accept: 'application/json' } })
      .then(response => response.json())
      .then(data => this.updateDowntimeIssues(data))
      .catch(error => console.error('Error fetching downtime issues:', error));
  }
  
  updateDowntimeIssues(data) {
    const downtimeIssuesSelect = this.downtimeIssueSelectTarget;
    downtimeIssuesSelect.innerHTML = `<option value="">${this.placeholderText}</option>`;
    data.forEach(issue => {
      const option = document.createElement("option");
      option.value = issue.id;
      option.textContent = issue.safe_name;
      downtimeIssuesSelect.appendChild(option);
    });
    this.validateForm(); 
  }

  startCounter(initialDuration) {
    this.startTime = initialDuration ? new Date(Date.now() - initialDuration) : new Date();
    localStorage.setItem("downtimeStartTime", this.startTime.getTime());

    this.interval = setInterval(this.updateCounter.bind(this), 1000);
  }

  stopCounter(event) {
    event.preventDefault();
    this.clearInterval();
    localStorage.removeItem("downtimeStartTime");
    this.updateCounter();
    this.element.querySelector("#new_downtime_form").submit();
  }

  clearInterval() {
    if (this.interval) {
      clearInterval(this.interval);
    }
  }

  updateCounter() {
    const elapsed = Date.now() - this.startTime.getTime();
    const hours = Math.floor(elapsed / (1000 * 60 * 60));
    const minutes = Math.floor((elapsed % (1000 * 60 * 60)) / (1000 * 60));
    const seconds = Math.floor((elapsed % (1000 * 60)) / 1000);

    const formattedTime = `${String(hours).padStart(2, "0")}:${String(minutes).padStart(2, "0")}:${String(seconds).padStart(2, "0")}`;
    this.counterTarget.textContent = formattedTime;
    this.durationFieldTarget.value = formattedTime;
  }

  validateForm() {
    const userSelected = this.userTarget.value.trim() !== "";
    const downtimeIssueSelected = this.downtimeIssueSelectTarget.value.trim() !== "";
    const submitButton = this.submitButtonTarget;

    submitButton.disabled = !(userSelected && downtimeIssueSelected);
  }
}
