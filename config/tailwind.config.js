const defaultTheme = require('tailwindcss/defaultTheme')

module.exports = {
  darkMode: 'class',
  content: [
    './public/*.html',
    './app/helpers/**/*.rb',
    './app/helpers/*.rb',
    './app/javascript/**/*.js',
    './app/views/**/*.{erb,haml,html,slim}',
    './app/views/**/**/*.{erb,haml,html,slim}',
    './app/views/**/**/**/*.{erb,haml,html,slim}',
    './node_modules/flowbite/**/*.js',
    './app/assets/stylesheets/*'
  ],
  theme: {
    extend: {
      colors: {
        secondary: '#3b5fff',
        darkprimary: '#191c20',
        darksecondary: '#2d2e32',
        darkelement: '#24272a',
        darkborder: '#3d3d3e',
        darkactive: '#2f2f30',
      },
    },
  },
  plugins: [
    require('@tailwindcss/forms'),
    require('@tailwindcss/aspect-ratio'),
    require('@tailwindcss/typography'),
  ],
}