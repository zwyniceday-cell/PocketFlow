package pocketflow

import (
	"encoding/json"
	"errors"
	"os"
)

type FileCheckpointStore struct {
	Path string
	Perm os.FileMode
}

func (s FileCheckpointStore) Load() (*Checkpoint, error) {
	if s.Path == "" {
		return nil, errors.New("checkpoint path is empty")
	}
	data, err := os.ReadFile(s.Path)
	if err != nil {
		if os.IsNotExist(err) {
			return nil, nil
		}
		return nil, err
	}
	var cp Checkpoint
	if err := json.Unmarshal(data, &cp); err != nil {
		return nil, err
	}
	return &cp, nil
}

func (s FileCheckpointStore) Save(cp Checkpoint) error {
	if s.Path == "" {
		return errors.New("checkpoint path is empty")
	}
	data, err := json.Marshal(cp)
	if err != nil {
		return err
	}
	perm := s.Perm
	if perm == 0 {
		perm = 0o600
	}
	return os.WriteFile(s.Path, data, perm)
}

func (s FileCheckpointStore) Clear() error {
	if s.Path == "" {
		return nil
	}
	if err := os.Remove(s.Path); err != nil && !os.IsNotExist(err) {
		return err
	}
	return nil
}
