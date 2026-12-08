{{/* Prefix for every object name, e.g. "store-backend". */}}
{{- define "store.fullname" -}}
{{- .Release.Name | trunc 40 | trimSuffix "-" -}}
{{- end -}}

{{/* Labels put on every object. */}}
{{- define "store.labels" -}}
app.kubernetes.io/part-of: gitops-store
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end -}}

{{/* Labels used to pick a component's pods. Call with (dict "ctx" $ "component" "backend"). */}}
{{- define "store.selectorLabels" -}}
app.kubernetes.io/instance: {{ .ctx.Release.Name }}
app.kubernetes.io/component: {{ .component }}
{{- end -}}

{{/* Name of the Secret holding passwords. */}}
{{- define "store.secretName" -}}
{{- if .Values.secrets.create -}}
{{ include "store.fullname" . }}-secrets
{{- else -}}
{{ required "secrets.existingSecret is required when secrets.create is false" .Values.secrets.existingSecret }}
{{- end -}}
{{- end -}}

{{/* Resources for the metrics sidecars. */}}
{{- define "store.exporterResources" -}}
{{ toYaml .Values.exporters.resources }}
{{- end -}}

{{/* Full image reference for an app component. */}}
{{- define "store.image" -}}
{{ .ctx.Values.imageRegistry }}/{{ .img.repository }}:{{ .img.tag }}
{{- end -}}

{{/* Kafka address the backend connects to (the stable DNS name of pod 0). */}}
{{- define "store.kafkaBootstrap" -}}
{{ include "store.fullname" . }}-kafka-0.{{ include "store.fullname" . }}-kafka-headless.{{ .Release.Namespace }}.svc.cluster.local:9092
{{- end -}}

{{/* Settings shared by every pod. */}}
{{- define "store.podDefaults" -}}
# Stops Kubernetes adding variables like KAFKA_PORT, which the Kafka image would misread as settings.
enableServiceLinks: false
automountServiceAccountToken: false
{{- with .Values.imagePullSecrets }}
imagePullSecrets:
  {{- range . }}
  - name: {{ . }}
  {{- end }}
{{- end }}
{{- end -}}
