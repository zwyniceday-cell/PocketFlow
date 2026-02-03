package main

import (
	"errors"
	"log"
	"os"

	"pocketflow-go/pocketflow"
)

func main() {
	logger := log.New(os.Stdout, "", log.LstdFlags)
	store := pocketflow.FileCheckpointStore{Path: "checkpoint.json"}
	shared := pocketflow.Shared{"input": "hello"}

	start := pocketflow.FuncNode{
		Name: "start",
		ExecF: func(_ any) (any, error) {
			return "world", nil
		},
		PostF: func(shared pocketflow.Shared, _ any, execRes any) (string, error) {
			shared["output"] = execRes
			return "default", nil
		},
	}

	finish := pocketflow.FuncNode{
		Name: "finish",
		ExecF: func(_ any) (any, error) {
			if shared["output"] == nil {
				return nil, errors.New("missing output")
			}
			return nil, nil
		},
	}

	flow := pocketflow.Flow{
		Start:  "start",
		Nodes:  map[string]pocketflow.Node{"start": start, "finish": finish},
		Next:   map[string]map[string]string{"start": {"default": "finish"}},
		Logger: logger,
		Store:  store,
	}

	if err := flow.Run(shared); err != nil {
		logger.Printf("flow failed: %v", err)
	}
}
