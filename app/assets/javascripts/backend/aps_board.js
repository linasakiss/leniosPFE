
const myObserver = new ResizeObserver(entries => {
    entries.forEach(entry => {
        console.log('width', entry.contentRect.width);
        console.log('height', entry.contentRect.height);
    });
});

document.addEventListener("DOMContentLoaded", function() {
    var resizable_elements = document.getElementsByClassName('aps-machine-workorder');

    Array.prototype.filter.call(resizable_elements, function(element){
        myObserver.observe(element);
    });
});
