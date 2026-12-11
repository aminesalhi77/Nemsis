extends RefCounted
class_name GeneMatchups
## Original seven-gene chart. This is rules data, not battle integration yet.
## Compare the selected attack gene with the defender's FIRST listed gene.

const CHART: JSON = preload("res://Data/gene_matchups.json")

static func normalize(gene: String) -> String:
	var name := gene.strip_edges().to_lower()
	# Older combat resources use elemental names rather than gene names.
	match name:
		"fire": return "Pyro"
		"water": return "Aqua"
		"earth": return "Terra"
	for entry in CHART.data.get("genes", []):
		if str(entry).to_lower() == name:
			return str(entry)
	return ""

static func first_gene(genes: Array) -> String:
	# Do not scan forward: later genes must never become the defensive gene.
	if genes.is_empty():
		return ""
	return normalize(str(genes[0]))

static func multiplier(attack_gene: String, defender_first_gene: String) -> float:
	var attack := normalize(attack_gene)
	var defense := normalize(defender_first_gene)
	var genes: Array = CHART.data.get("genes", [])
	var from: int = genes.find(attack)
	var to: int = genes.find(defense)
	if from < 0 or to < 0 or from == to:
		return 1.0
	var step: int = (to - from + genes.size()) % genes.size()
	return float(CHART.data.get("cycle", {}).get(str(step), 1.0))

static func versus_first_gene(attack_gene: String, defender_genes: Array) -> float:
	return multiplier(attack_gene, first_gene(defender_genes))

static func damage(base_damage: int, attack_gene: String, defender_genes: Array) -> int:
	return maxi(0, int(round(float(maxi(0, base_damage)) * versus_first_gene(attack_gene, defender_genes))))

static func matchups(attack_gene: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if normalize(attack_gene).is_empty():
		return result
	for gene in CHART.data.get("genes", []):
		result.append({"gene": str(gene), "multiplier": multiplier(attack_gene, str(gene))})
	return result
