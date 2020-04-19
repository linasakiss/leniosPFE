#!/bin/bash -e

case $1 in

  web)
    bundle exec rake assets:precompile
    exec puma -C config/puma.rb
  ;;

  delayed_jobs)
    exec bin/delayed_jobs_worker
  ;;

  *)
    exec "$@"
  ;;
esac

exit 0
