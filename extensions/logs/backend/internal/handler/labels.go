package handler

import (
	"context"
	"log/slog"
	"net/http"
	"strings"
	"time"

	"github.com/natrontech/argoplane/extensions/logs/backend/internal/logql"
	"github.com/natrontech/argoplane/extensions/logs/backend/internal/loki"
)

// Labels handles label discovery requests.
type Labels struct {
	loki *loki.Client
	auth *Authorizer
}

// NewLabels creates a Labels handler.
func NewLabels(loki *loki.Client, auth *Authorizer) *Labels {
	return &Labels{loki: loki, auth: auth}
}

// HandleLabels processes GET /api/v1/logs/labels requests.
// Security: requires namespace to prevent cross-namespace label enumeration.
func (h *Labels) HandleLabels(w http.ResponseWriter, r *http.Request) {
	namespace := r.URL.Query().Get("namespace")
	if namespace == "" {
		writeError(w, http.StatusBadRequest, "namespace is required")
		return
	}
	cluster, ok := h.auth.AuthorizeNamespace(w, r, namespace)
	if !ok {
		return
	}

	end := time.Now()
	start := end.Add(-1 * time.Hour)
	if s := r.URL.Query().Get("start"); s != "" {
		if t, err := time.Parse(time.RFC3339, s); err == nil {
			start = t
		}
	}
	if e := r.URL.Query().Get("end"); e != "" {
		if t, err := time.Parse(time.RFC3339, e); err == nil {
			end = t
		}
	}

	if end.Sub(start) > maxTimeRange {
		slog.Warn("clamping time range", "namespace", namespace, "requested", end.Sub(start).String(), "max", maxTimeRange.String())
		start = end.Add(-maxTimeRange)
	}

	ctx, cancel := context.WithTimeout(r.Context(), queryTimeout)
	defer cancel()

	var query string
	if p := r.URL.Query().Get("pods"); p != "" {
		query = logql.ForPods(namespace, strings.Split(p, ","), "")
	} else {
		query = logql.ForNamespace(namespace, "")
	}
	query = logql.WithCluster(query, h.auth.clusterLabel, cluster)
	labels, err := h.loki.LabelsWithQuery(ctx, query, start, end)
	if err != nil {
		slog.Warn("labels query failed", "error", err, "namespace", namespace)
		writeError(w, http.StatusBadGateway, "failed to query labels")
		return
	}

	writeJSON(w, labels)
}

// HandleLabelValues processes GET /api/v1/logs/label/{name}/values requests.
// Security: requires namespace to prevent cross-namespace value enumeration.
func (h *Labels) HandleLabelValues(w http.ResponseWriter, r *http.Request) {
	name := r.PathValue("name")
	if name == "" {
		writeError(w, http.StatusBadRequest, "label name is required")
		return
	}
	// The name becomes a Loki URL path segment; a valid label name cannot
	// carry dot segments or anything else that changes the path.
	if !validLabel.MatchString(name) {
		writeError(w, http.StatusBadRequest, "invalid label name")
		return
	}

	namespace := r.URL.Query().Get("namespace")
	if namespace == "" {
		writeError(w, http.StatusBadRequest, "namespace is required")
		return
	}
	cluster, ok := h.auth.AuthorizeNamespace(w, r, namespace)
	if !ok {
		return
	}

	end := time.Now()
	start := end.Add(-1 * time.Hour)
	if s := r.URL.Query().Get("start"); s != "" {
		if t, err := time.Parse(time.RFC3339, s); err == nil {
			start = t
		}
	}
	if e := r.URL.Query().Get("end"); e != "" {
		if t, err := time.Parse(time.RFC3339, e); err == nil {
			end = t
		}
	}

	if end.Sub(start) > maxTimeRange {
		slog.Warn("clamping time range", "namespace", namespace, "requested", end.Sub(start).String(), "max", maxTimeRange.String())
		start = end.Add(-maxTimeRange)
	}

	ctx, cancel := context.WithTimeout(r.Context(), queryTimeout)
	defer cancel()

	var query string
	if p := r.URL.Query().Get("pods"); p != "" {
		query = logql.ForPods(namespace, strings.Split(p, ","), "")
	} else {
		query = logql.ForNamespace(namespace, "")
	}
	query = logql.WithCluster(query, h.auth.clusterLabel, cluster)

	values, err := h.loki.LabelValues(ctx, name, query, start, end)
	if err != nil {
		slog.Warn("label values query failed", "label", name, "error", err)
		writeError(w, http.StatusBadGateway, "failed to query label values")
		return
	}

	writeJSON(w, values)
}
