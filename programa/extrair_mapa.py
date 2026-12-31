"""Extrai o mapa de opcoes de um arquivo de BIOS AMI (UEFI) e salva em mapas/.

So para quem mantem o projeto; quem usa o painel nao precisa de Python.
Uso: python extrair_mapa.py BIOS.rom "Fabricante" "Produto" "Versao da BIOS" "AAAA-MM-DD"
Sao os quatro textos da linha "Identificacao para o mapa" do relatorio. Nao altera o arquivo de BIOS.
"""
import json, lzma, re, struct, sys, uuid
from pathlib import Path

LZMA = uuid.UUID("EE4E5898-3914-4259-9D6E-DC7BD79403CF").bytes_le
LIMITE = 64 << 20
# Fora do mapa: AMITSESetup guarda a senha da BIOS; o GUID global tem ordem de boot e idioma.
IGNORAR = ("AMITSESetup", "8BE4DF61-93CA-11D2-AA0D-00E098032B8C")
u16 = lambda d, o: struct.unpack_from("<H", d, o)[0]
u32 = lambda d, o: struct.unpack_from("<I", d, o)[0]
u24 = lambda d, o: d[o] | d[o + 1] << 8 | d[o + 2] << 16
guid = lambda b: str(uuid.UUID(bytes_le=bytes(b))).upper()
texto = lambda b: bytes(b).split(b"\0")[0].decode("latin1")


def descomprimir(d, nivel=0):
    """Devolve a imagem e tudo que estiver em secoes LZMA dentro dela."""
    yield d
    i = -1
    while nivel < 4 and (i := d.find(LZMA, i + 1)) >= 0:
        if i + 20 > len(d):
            break
        inicio = u16(d, i + 16)
        for base in (i - 4, i - 8):  # cabecalho de secao comum e estendido
            try:
                x = lzma.LZMADecompressor(lzma.FORMAT_ALONE, memlimit=1 << 28).decompress(d[base + inicio:], LIMITE)
            except (lzma.LZMAError, ValueError):
                continue
            if len(x) > 4096:
                yield from descomprimir(x, nivel + 1)
                break


def ler_textos(d, p, tam):
    cab, q, fim, n, s = u32(d, p + 4), p + u32(d, p + 8), p + tam, 1, {}

    def ucs(a):
        b = a
        while d[b:b + 2] not in (b"\0\0", b""):
            b += 2
        return d[a:b].decode("utf-16le", "replace").strip(), b + 2

    while q < fim and d[q]:
        t = d[q]
        if t in (0x14, 0x15):
            s[n], q = ucs(q + (1 if t == 0x14 else 2)); n += 1
        elif t == 0x16:
            qtd = u16(d, q + 1); q += 3
            for _ in range(qtd):
                s[n], q = ucs(q); n += 1
        elif t == 0x20:
            s[n] = s.get(u16(d, q + 1), ""); n += 1; q += 3
        elif t == 0x21:
            n += u16(d, q + 1); q += 3
        elif t == 0x22:
            n += d[q + 1]; q += 2
        elif t == 0x30:
            q += d[q + 2] or fim
        elif t == 0x31:
            q += u16(d, q + 2) or fim
        elif t == 0x32:
            q += u32(d, q + 2) or fim
        else:
            break
    return texto(d[p + 46:p + cab]).lower(), s


def ler_menu(d, p, tam):
    s, q = {}, p + tam
    while q + 4 < len(d) and d[q + 3] != 0xDF and u24(d, q) >= 4:
        if d[q + 3] == 4:
            lingua, x = ler_textos(d, q, u24(d, q))
            if lingua.startswith("en") or not s:
                s = x
        q += u24(d, q)
    var, saida, atual, pilha, q = {}, [], None, [], p + 4
    while q < p + tam:
        op, n, abre = d[q], d[q + 1] & 0x7F, d[q + 1] & 0x80
        if n < 2:
            raise ValueError("nao e um menu")
        if op == 0x24:
            var[u16(d, q + 18)] = (texto(d[q + 22:q + n]), guid(d[q + 2:q + 18]), u16(d, q + 20))
        elif op == 0x26:
            var[u16(d, q + 2)] = (texto(d[q + 26:q + n]), guid(d[q + 4:q + 20]), u16(d, q + 24))
        elif op in (5, 6):
            v, nome = var.get(u16(d, q + 8)), s.get(u16(d, q + 2), "")
            atual = dict(nome=nome, var=v, offset=u16(d, q + 10), bytes=1 if op == 6 else 1 << (d[q + 13] & 3),
                         opcoes=[[0, "Disabled"], [1, "Enabled"]] if op == 6 else [])
            if v and nome:
                saida.append(atual)
        elif op == 9 and atual and d[q + 5] <= 4:
            w = {0: 1, 1: 2, 2: 4, 3: 8, 4: 1}[d[q + 5]]
            atual["opcoes"].append([int.from_bytes(d[q + 6:q + 6 + w], "little"), s.get(u16(d, q + 2), "")])
        if abre:
            pilha.append(op)
        if op == 0x29 and pilha and pilha.pop() in (5, 6):
            atual = None
        q += n
    return saida


def extrair(rom):
    var, perguntas, vistos = {}, [], set()
    for d in descomprimir(rom):
        for m in re.finditer(rb"\x02\x0e[\x80-\xff]", d, re.S):
            p = m.start() - 3
            if p < 0 or not 0x100 < u24(d, p) <= len(d) - p:
                continue
            try:
                menu = ler_menu(d, p, u24(d, p))
            except (ValueError, IndexError, struct.error):
                continue
            for x in menu:
                nome, g, tam = x.pop("var")
                chave = (nome, g, x["offset"], x["nome"])
                if nome in IGNORAR or g in IGNORAR or len(x["opcoes"]) < 2 or x["offset"] + x["bytes"] > tam or chave in vistos:
                    continue
                if var.setdefault(nome, dict(guid=g, tamanho=tam)) != dict(guid=g, tamanho=tam):
                    continue  # mesmo nome com outro formato: ambiguo, fica de fora
                vistos.add(chave)
                perguntas.append(dict(nome=x["nome"], var=nome, offset=x["offset"], bytes=x["bytes"], opcoes=x["opcoes"]))
    return dict(variaveis={k: v for k, v in var.items() if any(p["var"] == k for p in perguntas)}, perguntas=perguntas)


if __name__ == "__main__":
    if len(sys.argv) != 6 or not re.fullmatch(r"\d{4}-\d{2}-\d{2}", sys.argv[5]):
        sys.exit(__doc__)
    fab, prod, versao, data = (a.strip() for a in sys.argv[2:])
    mapa = extrair(Path(sys.argv[1]).read_bytes())
    if "Setup" not in mapa["variaveis"]:
        sys.exit("Nenhum menu AMI com a variavel Setup foi encontrado. A BIOS pode nao ser AMI UEFI ou usar outra compressao.")
    destino = Path(__file__).parent / "mapas" / (re.sub(r"[^A-Za-z0-9]+", "_", f"{prod} {versao}").strip("_") + ".json")
    destino.write_text(json.dumps(dict(fabricante=fab, produto=prod, bios=versao, data=data, **mapa), ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"{destino.name}: {len(mapa['perguntas'])} opcoes em {len(mapa['variaveis'])} variaveis, {destino.stat().st_size // 1024} KB")
