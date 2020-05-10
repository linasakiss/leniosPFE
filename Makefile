NAMESPACE ?= leanios
# Image name
NAME := leanios-core
# Docker registry
REGISTRY ?= index.docker.io
# Docker image reference
IMG := ${REGISTRY}/${NAMESPACE}/${NAME}
# tag of nginx
IMG_VERSION ?= latest

render_prod_stack:
	@echo "Render Stack file";
	sed -e "s/@LEANIOS_DOCKER_IMAGE_TAG/${IMG_VERSION}/" -i docker-compose.yml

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

.PHONY: rails delayed_jobs render_prod_stack build push clean
