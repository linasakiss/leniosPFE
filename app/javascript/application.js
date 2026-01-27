import { Turbo } from "./@hotwired/turbo-rails"
import "./src/darkmode"
import "./src/usecsv"
import "./src/intializer"
import "controllers"



Turbo.session.drive = false;

class ProductSelect {
  constructor(selector = '.product-select') {
    this.selector = selector;
    this.initAll();
    this.bindEvents();
  }

  formatProduct(product) {
    if (!product.id) return product.text;
  
    // Get name and reference from data attributes
    const name = $(product.element).data('name') || '';
    const reference = $(product.element).data('reference') || '';
  
    return $(`
      <div class="leading-tight">
        <div class="font-medium text-gray-900">${name}</div>
        ${reference ? `<div class="text-xs text-gray-800">${reference}</div>` : ''}
      </div>
    `);
  }
  
  
  initSelect(context = document) {
    const $elements = $(context).find(this.selector);
    if (!$elements.length) return;

    $elements.each((_, el) => {
      const $el = $(el);

      if ($el.hasClass('select2-hidden-accessible')) {
        $el.select2('destroy');
      }

      $el.select2({
        templateResult: (p) => this.formatProduct(p),
        templateSelection: (p) => this.formatProduct(p),
        escapeMarkup: m => m,
        width: '100%'
      });

      requestAnimationFrame(() => {
        const container = $el.next('.select2');
        container
          .find('.select2-selection--single')
          .addClass('h-14 flex items-center');

        container
          .find('.select2-selection__rendered')
          .addClass('flex flex-col justify-center leading-tight');
      });
    });
  }

  initMaterialize(context = document) {
    $(context).find('.collapsible').collapsible({ accordion: false });
    $(context).find('.datepicker').datepicker();

    $(context).find('.date').datepicker({
      format: 'yyyy-mm-dd',
      autoClose: true,
      showClearBtn: true,
      container: 'body'
    });
  }

  initAll(context = document) {
    this.initMaterialize(context);
    this.initSelect(context);
  }

  bindEvents() {
    document.addEventListener('turbo:load', () => this.initAll());
    document.addEventListener('turbo:frame-load', (event) => this.initAll(event.target));

    document.addEventListener('change', (e) => {
      if (e.target.matches('[name*="batch_sync_link"]')) {
        requestAnimationFrame(() => this.initSelect());
      }
    });
  }
}

window.ProductSelectInstance = new ProductSelect();






