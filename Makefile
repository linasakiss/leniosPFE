NAMESPACE ?= leanios
# Image name
NAME := leanios-core
# Docker registry
REGISTRY ?= index.docker.io
# Docker image reference
IMG := ${REGISTRY}/${NAMESPACE}/${NAME}
# tag of nginx
IMG_VERSION ?= latest
TIME_IMG_VERSION ?=  ${IMG_VERSION}-`date +'%Y-%m-%d-%H%M%S'`

# HELM_CHART_URL  ?= https://leanios.jfrog.io/artifactory/helm-charts/
# HELM_CHART_USER ?= leanios

render_prod_stack:
	@echo "Render Stack file";
	sed -e "s/@LEANIOS_DOCKER_IMAGE_TAG/${IMG_VERSION}/" -i docker-compose.yml

build:
	@echo "Building docker image";
	@docker build  -t ${IMG}:${IMG_VERSION} .

push:
	@echo "Push docker image";
	@docker push ${IMG}:${IMG_VERSION}
	@docker tag  ${IMG}:${IMG_VERSION} ${IMG}:${TIME_IMG_VERSION}
	@docker push ${IMG}:${TIME_IMG_VERSION}

clean:
	@docker rmi -f ${IMG}:${IMG_VERSION}

delayed_jobs:
	bundle exec rake jobs:work

rails:
	bundle exec rails s

rails_dev:
	bin/dev

# Build Helm Chart
# build_chart:
# 	@echo "Building the Helm Chart ..."; \
# 	helm package helm_chart/leanios-core/ --destination helm_chart/

# Push Helm Chart
# push_chart:
# 	$(eval VERSION := $(shell helm show chart helm_chart/*/ | awk '$$1 == "version:"  {print $$2}'))
# 	$(eval CHART_NAME := $(shell echo "leanios-core-"${VERSION}".tgz"))
# 	@echo "chart: ${CHART_NAME}"; \
# 	curl  -u${HELM_CHART_USER} -T helm_chart/${CHART_NAME} "${HELM_CHART_URL}/${CHART_NAME}"

.PHONY: rails delayed_jobs render_prod_stack build push cleann #build_chart push_chart
