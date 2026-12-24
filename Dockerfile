FROM public.ecr.aws/socrata/runit-elixir-jammy:1.17 AS base

ENV ERL_FLAGS="+JMsingle true"

WORKDIR /app
COPY . .

FROM base AS test
RUN  mix deps.get
RUN  mix test

FROM test AS compile

RUN mix hex.build

FROM compile AS publish

RUN --mount=type=secret,required=true,id=TYLER_ARTIFACTORY_USERNAME,env=TYLER_ARTIFACTORY_USERNAME \
    --mount=type=secret,required=true,id=TYLER_ARTIFACTORY_TOKEN,env=TYLER_ARTIFACTORY_TOKEN \
    elixir upload.exs
