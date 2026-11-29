extends SceneTree
## A chave que assina as atualizações (doc §171).
##   --gerar <privada>              cria o par de chaves RSA, grava a privada (fora do repositório) e mostra a
##                                  pública, que vai em `CHAVE_PUBLICA` no scripts/atualizacao.gd
##   --assinar <arquivo> <privada>  grava <arquivo>.sig
##   --conferir <arquivo>           confere <arquivo>.sig com a chave pública do jogo (sai com 0 se bate)
## Uso: godot --headless --path . -s tools/chave_atualizacao.gd -- --assinar build/atualizacao/1.2.1/atualizacao.json ~/.config/fagulha/atualizacao.key


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var cod := 1
	if a.size() >= 2 and a[0] == "--gerar":
		cod = _gerar(a[1])
	elif a.size() >= 3 and a[0] == "--assinar":
		cod = _assinar(a[1], a[2])
	elif a.size() >= 2 and a[0] == "--conferir":
		cod = _conferir(a[1])
	else:
		printerr("uso: --gerar <privada> | --assinar <arquivo> <privada> | --conferir <arquivo>")
	quit(cod)


func _gerar(privada: String) -> int:
	if FileAccess.file_exists(privada):
		printerr("já existe uma chave em ", privada, ": não sobrescrevo")
		return 1
	DirAccess.make_dir_recursive_absolute(privada.get_base_dir())
	var k := Crypto.new().generate_rsa(3072)
	if k.save(privada, false) != OK:
		printerr("não gravou ", privada)
		return 1
	print(k.save_to_string(true))
	return 0


func _assinar(arquivo: String, privada: String) -> int:
	var k := CryptoKey.new()
	if k.load(privada, false) != OK:
		printerr("não leu a chave ", privada)
		return 1
	var dados := FileAccess.get_file_as_bytes(arquivo)
	if dados.is_empty():
		printerr("não leu ", arquivo)
		return 1
	var sig := Crypto.new().sign(HashingContext.HASH_SHA256, _sha256(dados), k)
	var f := FileAccess.open(arquivo + ".sig", FileAccess.WRITE)
	if f == null or sig.is_empty():
		printerr("não assinou")
		return 1
	f.store_buffer(sig)
	print("assinado: ", arquivo, ".sig")
	return 0


func _conferir(arquivo: String) -> int:
	var dados := FileAccess.get_file_as_bytes(arquivo)
	var sig := FileAccess.get_file_as_bytes(arquivo + ".sig")
	var at: Script = load("res://scripts/atualizacao.gd")
	if at.call("conferir", dados, sig):
		print("assinatura confere com a chave do jogo")
		return 0
	printerr("assinatura NÃO confere")
	return 1


static func _sha256(dados: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(dados)
	return h.finish()
