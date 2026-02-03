package pocketflow

type FuncNode struct {
	Name  string
	PrepF func(shared Shared) (any, error)
	ExecF func(prep any) (any, error)
	PostF func(shared Shared, prepRes any, execRes any) (string, error)
}

func (n FuncNode) ID() string {
	return n.Name
}

func (n FuncNode) Prep(shared Shared) (any, error) {
	if n.PrepF == nil {
		return nil, nil
	}
	return n.PrepF(shared)
}

func (n FuncNode) Exec(prep any) (any, error) {
	if n.ExecF == nil {
		return nil, nil
	}
	return n.ExecF(prep)
}

func (n FuncNode) Post(shared Shared, prepRes any, execRes any) (string, error) {
	if n.PostF == nil {
		return "default", nil
	}
	return n.PostF(shared, prepRes, execRes)
}
