{{/*
Expand the name of the chart.
*/}}
{{- define "argoplane.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "argoplane.fullname" -}}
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
Chart label values.
*/}}
{{- define "argoplane.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels applied to every resource.
*/}}
{{- define "argoplane.labels" -}}
helm.sh/chart: {{ include "argoplane.chart" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: argoplane
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- with .Values.global.commonLabels }}
{{ toYaml . }}
{{- end }}
{{- end }}

{{/*
Extension-specific labels. Call with a dict containing "name", "root" (top-level context).
*/}}
{{- define "argoplane.extensionLabels" -}}
{{ include "argoplane.labels" .root }}
app.kubernetes.io/name: {{ printf "argoplane-%s-backend" .name }}
app.kubernetes.io/component: {{ .name }}
{{- end }}

{{/*
Extension selector labels for Deployment/Service matching.
*/}}
{{- define "argoplane.extensionSelectorLabels" -}}
app.kubernetes.io/name: {{ printf "argoplane-%s-backend" .name }}
app.kubernetes.io/part-of: argoplane
{{- end }}

{{/*
Resolve image tag: use extension-level tag, fall back to Chart.AppVersion.
*/}}
{{- define "argoplane.imageTag" -}}
{{- .tag | default $.appVersion }}
{{- end }}

{{/*
An extension entry with extensionDefaults filled in for the keys it doesn't
set. Shallow on purpose: a deep merge can't turn a default `true` into `false`
(serviceAccount.create) or drop a key. Call with a dict containing "ext" and
"root"; returns YAML, so use with fromYaml.
*/}}
{{- define "argoplane.extensionValues" -}}
{{- $merged := deepCopy .ext }}
{{- range $key, $val := .root.Values.extensionDefaults }}
{{- if not (hasKey $merged $key) }}
{{- $_ := set $merged $key (deepCopy $val) }}
{{- end }}
{{- end }}
{{- toYaml $merged }}
{{- end }}

{{/*
Init containers that put the UI bundles into argocd-server's /tmp/extensions.
The first copies the enabled built-in bundles from the ArgoPlane image; each
extension with ui.image gets its own, which copies into a folder named after
the extension so bundles from different images can't collide.
*/}}
{{- define "argoplane.uiInitContainers" -}}
{{- $builtin := list }}
{{- $external := dict }}
{{- range $name, $ext := .Values.extensions }}
{{- if $ext.enabled }}
{{- if and $ext.ui $ext.ui.image }}
{{- $_ := set $external $name $ext.ui.image }}
{{- else }}
{{- $builtin = append $builtin $name }}
{{- end }}
{{- end }}
{{- end }}
{{- if .Values.argocd.branding.enabled }}
{{- $builtin = append $builtin "argoplane-links" }}
{{- end }}
{{- $builtin = append $builtin "argoplane" }}
{{- $img := .Values.argocd.uiExtensions.image }}
- name: argoplane-extensions
  image: "{{ $img.repository }}:{{ $img.tag | default .Chart.AppVersion }}"
  env:
    - name: ENABLED_EXTENSIONS
      value: {{ join "," $builtin | quote }}
  volumeMounts:
    - name: extensions
      mountPath: /tmp/extensions
{{- range $name, $image := $external }}
- name: argoplane-ext-{{ $name }}
  image: "{{ required (printf "extensions.%s.ui.image.repository is required" $name) $image.repository }}:{{ required (printf "extensions.%s.ui.image.tag is required" $name) $image.tag }}"
  imagePullPolicy: {{ $image.pullPolicy | default "IfNotPresent" }}
  command: ["sh", "-c", "mkdir -p /tmp/extensions/{{ $name }} && cp /extensions/extension*.js /tmp/extensions/{{ $name }}/"]
  volumeMounts:
    - name: extensions
      mountPath: /tmp/extensions
{{- end }}
{{- end }}

{{/*
ArgoCD namespace.
*/}}
{{- define "argoplane.argocdNamespace" -}}
{{- .Values.argocd.namespace | default "argocd" }}
{{- end }}

{{/*
Image pull secrets.
*/}}
{{- define "argoplane.imagePullSecrets" -}}
{{- with .Values.global.imagePullSecrets }}
imagePullSecrets:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end }}
