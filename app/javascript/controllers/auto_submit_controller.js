import { Controller } from "@hotwired/stimulus"

// 値が変わったらフォームを送信する
export default class extends Controller {
  submit() {
    this.element.requestSubmit()
  }
}
