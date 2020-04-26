#!/bin/sh -e

case $1 in

  web)
    exec puma -C config/puma.rb
  ;;

  delayed_jobs)
    exec bin/delayed_job_worker
  ;;

  *)
    exec "$@"
  ;;
esac

exit 0
