NAMESPACE ?= leanios
# Image name
NAME := leanios-core
# Docker registry
REGISTRY ?= index.docker.io
# Docker image reference
IMG := ${REGISTRY}/${NAMESPACE}/${NAME}
# tag of nginx
IMG_VERSION ?= latest
BRANCH ?= develop


stage_deploy:
	@echo "Start Deployment";
	yes | docker system prune -a;
	git fetch && git reset --hard origin/${BRANCH};
	docker-compose -f docker-compose-stage.yml build && \
	docker-compose -f docker-compose-stage.yml run app bundle exec rake db:extensions db:migrate db:seed RAILS_ENV=staging && \
	docker-compose -f docker-compose-stage.yml up -d


build:
	@echo "Building docker image";
	@docker build  -t ${IMG}:${IMG_VERSION} .

push:
	@echo "Push docker image";
	@docker push ${IMG}:${IMG_VERSION}

clean:
	@docker rmi -f ${IMG}:${IMG_VERSION}

delayed_jobs:
	bundle exec rake jobs:work

rails:
	bundle exec rails s

.PHONY: rails delayed_jobs build push clean stage_deploy
