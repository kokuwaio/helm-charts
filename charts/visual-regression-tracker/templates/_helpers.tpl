{{/*
Expand the name of the chart.
*/}}
{{- define "visual-regression-tracker.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "visual-regression-tracker.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "visual-regression-tracker.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "visual-regression-tracker.labels" -}}
helm.sh/chart: {{ include "visual-regression-tracker.chart" . }}
{{ include "visual-regression-tracker.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "visual-regression-tracker.selectorLabels" -}}
app.kubernetes.io/name: {{ include "visual-regression-tracker.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "visual-regression-tracker.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "visual-regression-tracker.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
elasticsearch secret name
*/}}
{{- define "visual-regression-tracker.elasticsearchSecretName" -}}
{{- if .Values.secrets.elasticsearch.useExisting -}}
{{ .Values.secrets.elasticsearch.secretName }}
{{- else -}}
{{ template "visual-regression-tracker.fullname" . }}-{{ .Values.secrets.elasticsearch.secretName }}
{{- end -}}
{{- end -}}

{{/*
jwt secret name
*/}}
{{- define "visual-regression-tracker.jwtSecretName" -}}
{{- if .Values.secrets.jwt.useExisting -}}
{{ .Values.secrets.jwt.secretName }}
{{- else -}}
{{ template "visual-regression-tracker.fullname" . }}-{{ .Values.secrets.jwt.secretName }}
{{- end -}}
{{- end -}}

{{/*
postgresql secret name
*/}}
{{- define "visual-regression-tracker.postgresqlSecretName" -}}
{{- if .Values.secrets.postgresql.useExisting -}}
{{ .Values.secrets.postgresql.secretName }}
{{- else -}}
{{ template "visual-regression-tracker.fullname" . }}-{{ .Values.secrets.postgresql.secretName }}
{{- end -}}
{{- end -}}

{{/*
vrt secret name
*/}}
{{- define "visual-regression-tracker.vrtSecretName" -}}
{{- if .Values.secrets.defaults.useExisting -}}
{{ .Values.secrets.defaults.secretName }}
{{- else -}}
{{ template "visual-regression-tracker.fullname" . }}-{{ .Values.secrets.defaults.secretName }}
{{- end -}}
{{- end -}}

{{/*
vrt env secret name
*/}}
{{- define "visual-regression-tracker.envSecretName" -}}
{{- if .Values.secrets.envConfig.useExisting -}}
{{ .Values.secrets.envConfig.secretName }}
{{- else -}}
{{ template "visual-regression-tracker.fullname" . }}-{{ .Values.secrets.envConfig.secretName }}
{{- end -}}
{{- end -}}

{{/*
Escape a value for a single quoted JavaScript string
*/}}
{{- define "visual-regression-tracker.jsString" -}}
{{- . | toString | replace "\\" "\\\\" | replace "'" "\\'" -}}
{{- end -}}

{{/*
JWT secret: vrtConfig.jwt.pass, else the one already in the release's secret, else a new random one.
VRT refuses the publicly known sample secrets, so they are never kept.
A generated secret is cached in .Values, so the Secret and the StatefulSet's checksum get the same value.
*/}}
{{- define "visual-regression-tracker.jwtSecret" -}}
{{- if not (hasKey .Values.vrtConfig.jwt "generatedPass") -}}
{{- $_ := set .Values.vrtConfig.jwt "generatedPass" (include "visual-regression-tracker.jwtSecretValue" .) -}}
{{- end -}}
{{- .Values.vrtConfig.jwt.generatedPass -}}
{{- end -}}

{{- define "visual-regression-tracker.jwtSecretValue" -}}
{{- $public := list "jwtPrivateKey" "vrt-local-development-only-jwt-secret" -}}
{{- /* VRT trims JWT_SECRET before it checks it, so compare trimmed values */ -}}
{{- if trim (toString .Values.vrtConfig.jwt.pass) -}}
{{- if has (trim (toString .Values.vrtConfig.jwt.pass)) $public -}}
{{- fail "vrtConfig.jwt.pass is a publicly known sample value, which VRT refuses: set a random one, e.g. `openssl rand -hex 32`, or leave it empty to generate one" -}}
{{- end -}}
{{- .Values.vrtConfig.jwt.pass -}}
{{- else -}}
{{- $value := "" -}}
{{- $existing := lookup "v1" "Secret" .Release.Namespace (include "visual-regression-tracker.jwtSecretName" .) -}}
{{- if and $existing $existing.data -}}
{{- $value = index $existing.data .Values.secrets.jwt.secretKey | default "" | b64dec -}}
{{- end -}}
{{- if or (not (trim $value)) (has (trim $value) $public) -}}
{{- $value = randAlphaNum 64 -}}
{{- end -}}
{{- $value -}}
{{- end -}}
{{- end -}}
