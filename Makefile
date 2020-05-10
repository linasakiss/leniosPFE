NAMESPACE ?= leanios
# Image name
NAME := leanios-core
# Docker registry
REGISTRY ?= index.docker.io
# Docker image reference
IMG := ${REGISTRY}/${NAMESPACE}/${NAME}
# tag of nginx
IMG_VERSION ?= latest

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

.PHONY: rails delayed_jobs build push clean
