#!/bin/bash -e

case $1 in

  web)
    bundle exec rake assets:precompile
    exec puma -C config/puma.rb
  ;;
  
  *)
    exec "$@"
  ;;
esac

exit 0
