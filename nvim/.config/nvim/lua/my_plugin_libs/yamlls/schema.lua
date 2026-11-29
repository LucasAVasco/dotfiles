local schemastore = require('schemastore')

---@type table<string, string[]> Maps the schema URL to its file matches
local schemas = schemastore.yaml.schemas()

-- Configure the patterns for kubernetes files

schemas.kubernetes = {
	'templates/**', -- Helm templates
	'k8s/*.yaml',
	'k8s-*.yaml',
	'k3s/*.yaml',
	'k3s-*.yaml',
	'k8s/*.yml',
	'k8s-*.yml',
	'k3s/*.yml',
	'k3s-*.yml',

	-- Editing an existing instance with `kubectl edit`
	'kubectl-edit-*.yaml',
	'kubectl-edit-*.yml',
}

-- Support to 'helmfile.yml.gotmpl' and 'helmfile.yaml.gotmpl'

local helmfile_schema = schemas['https://www.schemastore.org/helmfile.json']
MYFUNC.array_concat(helmfile_schema, {
	'helmfile.y[a]ml',
	'helmfile.y[a]ml.gotmpl',
	'**/helmfile.d/**/*.y[a]ml',
	'**/helmfile.d/**/*.y[a]ml.gotmpl',
})

-- Local JSON schemas

local function override_with_local_json_schema(path, patterns)
	path = vim.fn.expand(path)
	if vim.fn.filereadable(path) == 1 then
		schemas[path] = patterns
	end
end

override_with_local_json_schema('~/Repositories/falcula/json-schemas/project.schema.json', {
	'falcula.yaml',
	'falcula.local.yaml',
	'falcula.yml',
	'falcula.local.yml',
})

override_with_local_json_schema('~/Repositories/falcula/json-schemas/config.schema.json', {
	'**/.config/falcula/config.yaml',
})

override_with_local_json_schema('~/Repositories/falcula/json-schemas/theme.schema.json', {
	'**/.config/falcula/themes/*.yaml',
})

override_with_local_json_schema('~/Repositories/actqemu/json-schemas/actqemu.schema.json', {
	'actqemu.yaml',
	'actqemu-local.yaml',
})

return schemas
