FROM ruby:2.7.6-alpine

ENV PORT 8080
ENV RACK_ENV=production RAILS_ENV=production
ENV RAILS_LOG_TO_STDOUT=true
ENV SECRET_KEY_BASE changeme
ENV RAILS_SERVE_STATIC_FILES=true

EXPOSE 8080

ENTRYPOINT ["/docker-entrypoint.sh"]


RUN addgroup -g 1000 rails && \
    adduser -S -G rails -u 1000 -h /application rails && \
    chown -R rails /usr/local/bundle && \
    apk update && \
    apk add linux-headers build-base tzdata curl nodejs yarn postgresql-dev git grep && \
    apk add --no-cache imagemagick && \
    apk add ttf-freefont

USER rails

RUN gem install bundler -v 1.17.3 && \
    bundle config build.nokogiri --use-system-libraries && \
    rm -rf /usr/lib/lib/ruby/gems/*/cache/*

USER root

ADD . /application
WORKDIR /application
COPY ./docker-entrypoint.sh /
RUN chown -R rails /application && \
    git config --global --add safe.directory /application && \
    bundle install --without development test && \
    bundle exec rake assets:precompile
