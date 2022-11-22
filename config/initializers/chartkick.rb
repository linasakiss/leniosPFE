COLORS = ['#142459', '#176ba0', '#dc2625', '#19aade', '#1ac9e6', '#18c9e5', '#18e5bd', '#6df0d2', '#c7f9ee', '#29066b', '#7d3bc1', '#af4bce', '#db4cb2', '#ec548c', '#ec548b', '#ea7469', '#f0a58f', '#fceae6', '#830401', '#c02323', '#de542c', '#ef7e32', '#ee9a3a', '#eabd3b', '#e7e34e', '#f8f3bf'].freeze
Chartkick.options = {
  height: '420px',
  colors: Array.new(8, COLORS).flatten
}

RenderAsync.configuration.jquery = true
