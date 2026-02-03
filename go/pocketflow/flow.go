package pocketflow

import (
	"errors"
	"log"
)

type Shared map[string]any

type Node interface {
	ID() string
	Prep(shared Shared) (any, error)
	Exec(prep any) (any, error)
	Post(shared Shared, prepRes any, execRes any) (string, error)
}

type Checkpoint struct {
	Node   string `json:"node"`
	Shared Shared `json:"shared"`
}

type CheckpointStore interface {
	Load() (*Checkpoint, error)
	Save(cp Checkpoint) error
	Clear() error
}

type Flow struct {
	Start  string
	Nodes  map[string]Node
	Next   map[string]map[string]string
	Logger *log.Logger
	Store  CheckpointStore
}

func (f Flow) Run(shared Shared) error {
	if f.Start == "" {
		return errors.New("flow has no start node")
	}
	if f.Logger == nil {
		f.Logger = log.Default()
	}
	cur := f.Start
	if f.Store != nil {
		if cp, err := f.Store.Load(); err == nil && cp != nil && cp.Node != "" {
			cur, shared = cp.Node, cp.Shared
		}
	}

	for cur != "" {
		node, ok := f.Nodes[cur]
		if !ok {
			return errors.New("missing node: " + cur)
		}
		f.Logger.Printf("node:start name=%s", cur)

		prepRes, err := node.Prep(shared)
		if err != nil {
			return f.handleError(cur, shared, err)
		}
		execRes, err := node.Exec(prepRes)
		if err != nil {
			return f.handleError(cur, shared, err)
		}
		action, err := node.Post(shared, prepRes, execRes)
		if err != nil {
			return f.handleError(cur, shared, err)
		}
		if action == "" {
			action = "default"
		}

		next := f.Next[cur][action]
		f.Logger.Printf("node:end name=%s action=%s next=%s", cur, action, next)
		if next == "" {
			if f.Store != nil {
				_ = f.Store.Clear()
			}
			return nil
		}
		if f.Store != nil {
			_ = f.Store.Save(Checkpoint{Node: next, Shared: shared})
		}
		cur = next
	}
	return nil
}

func (f Flow) handleError(cur string, shared Shared, err error) error {
	f.Logger.Printf("node:error name=%s err=%v", cur, err)
	if f.Store != nil {
		_ = f.Store.Save(Checkpoint{Node: cur, Shared: shared})
	}
	return err
}
