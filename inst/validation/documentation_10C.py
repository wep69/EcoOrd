#!/usr/bin/env python3
"""Generate or verify source documentation catalog; no R execution."""
import argparse
import csv
import html
import io
import os
from pathlib import Path
import re
import sys
from urllib.parse import quote


def catalog(root):
    rows = []
    def add(kind, ident, title, path, status):
        p = root / path
        if not p.is_file() or not p.resolve().is_relative_to(root.resolve()):
            raise ValueError(f'Missing or unsafe catalog target: {path}')
        rows.append(dict(category=kind, identifier=ident, title=title,
                         path=p.relative_to(root).as_posix(), status=status))
    for p in sorted((root/'vignettes').glob('v*.Rmd')):
        match = re.search(r'^title:\s*(.+)$', p.read_text(encoding='utf-8'), re.M)
        if not match: raise ValueError(f'Missing vignette title: {p.name}')
        add('Vinhetas', p.stem[:3], match.group(1).strip('"\''), p.relative_to(root), 'Fonte R Markdown; compilação pendente')
    ids = [r['identifier'] for r in rows]
    if ids != [f'v{i:02d}' for i in range(65)]: raise ValueError('Unexpected vignette sequence')
    aliases = {}
    for p in sorted((root/'man').glob('*.Rd')):
        for a in re.findall(r'^\\alias\{([^}]+)\}', p.read_text(encoding='utf-8'), re.M):
            if a in aliases: raise ValueError(f'Duplicate help alias: {a}')
            aliases[a] = p
    exports = re.findall(r'^export\(([^)]+)\)', (root/'NAMESPACE').read_text(encoding='utf-8'), re.M)
    if len(exports) != len(set(exports)): raise ValueError('Duplicate exports')
    for a in sorted(exports):
        if a not in aliases: raise ValueError(f'Missing alias: {a}')
        p = aliases[a]
        title = re.search(r'^\\title\{([^\n]+)\}', p.read_text(encoding='utf-8'), re.M)
        add('Funções exportadas', a, title.group(1) if title else a, p.relative_to(root), 'Ajuda Rd; execução pendente')
    with (root/'inst/infographics/catalogo-infograficos.csv').open(encoding='utf-8',newline='') as f:
        for r in csv.DictReader(f):
            add('Infográficos', r['numero'], r['titulo'], Path('inst/infographics')/r['arquivo_svg'], 'Histórico quantitativo' if r['tipo']=='quantitativo' else 'Esquemático de versão anterior')
    for p in sorted((root/'inst/cheatsheets').glob('cheatsheet-*.pdf')):
        add('Fichas de consulta', p.stem, p.stem, p.relative_to(root), 'PDF anterior; não regenerado')
    for p in sorted((root/'inst/cookbook/ex').glob('*.R')):
        add('Exemplos', p.stem, p.stem, p.relative_to(root), 'Fonte histórica; reexecução pendente')
    for path,title,status in [
        ('inst/documentation/manual.html','Manual técnico HTML','Base 10C preservada; renderização estática'),
        ('inst/documentation/manual.pdf','Manual técnico PDF','Base 10C preservada; renderização estática'),
        ('inst/documentation/manual.md','Manual técnico Markdown','Base 10C preservada; fonte'),
        ('inst/documentation/proposta-artigo.md','Proposta de artigo','Prospectiva; sem resultados novos'),
        ('inst/infographics/atlas-infograficos.pdf','Atlas de infográficos','PDF histórico'),
        ('inst/infographics/indice.html','Índice de infográficos','Histórico'),
        ('inst/cookbook/cookbook.html','Cookbook HTML','Resultados históricos'),
        ('inst/references/EcoOrd-References.bib','Referências BibTeX','Metadados a revisar'),
        ('inst/references/EcoOrd-References.ris','Referências RIS','Metadados a revisar'),
        ('inst/references/EcoOrd-References.pdf','Referências PDF','PDF anterior'),
        ('inst/validation/VALIDACAO_LOCAL_10B.md','Guia de execução local','Interface mantida; execução nativa pendente'),
        ('inst/validation/DISTRIBUICAO_10D.md','Guia de distribuição','Histórico 10D; integridade estática'),
        ('inst/validation/VALIDACAO_FINAL_10E.md','Guia final da candidata','Atual; execução nativa pendente'),
        ('inst/validation/release-review-09E.csv','Critérios de revisão','Revisão humana pendente'),
    ]: add('Documentos centrais',path.split('/')[-1],title,path,status)
    keys=[(r['category'],r['identifier']) for r in rows]
    if len(keys)!=len(set(keys)): raise ValueError('Duplicate catalog identifier')
    return rows


def serialize(root, rows):
    output=io.StringIO(newline=''); w=csv.DictWriter(output,fieldnames=['category','identifier','title','path','status'],lineterminator='\n'); w.writeheader();w.writerows(rows)
    version=re.search(r'^Version:\s*(\S+)',(root/'DESCRIPTION').read_text(encoding='utf-8'),re.M).group(1)
    esc=html.escape
    head=f'''<!doctype html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>EcoOrd | Catálogo</title><style>body{{font:16px/1.55 system-ui,sans-serif;color:#182c36;max-width:1100px;margin:32px auto;padding:0 20px}}h1,h2{{color:#164c57}}table{{border-collapse:collapse;width:100%;margin:12px 0 32px}}th,td{{padding:8px 12px;border-bottom:1px solid #cbd5da;text-align:left;vertical-align:top;overflow-wrap:anywhere}}th{{background:#e7f1f2}}a{{color:#135b80}}small{{color:#465860}}@media(max-width:600px){{th,td{{padding:5px;font-size:13px}}}}</style><h1>EcoOrd | Catálogo da documentação</h1><p>Versão {esc(version)}. Catálogo da árvore-fonte extraída, não da instalação R. Vinhetas não compiladas. Materiais históricos não certificam esta candidata.</p><p>{len(rows)} registros. Os títulos das fontes são preservados; os estados de validação são declarados separadamente.</p>'''
    parts=[head]; categories=list(dict.fromkeys(r['category'] for r in rows))
    parts.append('<nav>'+ ' · '.join(f'<a href="#sec{i}">{esc(c)}</a>' for i,c in enumerate(categories))+'</nav>')
    for i,c in enumerate(categories):
        group=[r for r in rows if r['category']==c]
        parts.append(f'<h2 id="sec{i}">{esc(c)} ({len(group)})</h2><table><thead><tr><th>Identificador</th><th>Documento</th><th>Estado</th></tr></thead><tbody>')
        for r in group:
            href=quote(os.path.relpath(root/r['path'],root/'inst/documentation').replace(os.sep,'/'),safe='/')
            parts.append(f'<tr><td>{esc(r["identifier"])}</td><td><a href="{href}">{esc(r["title"])}</a></td><td>{esc(r["status"])}</td></tr>')
        parts.append('</tbody></table>')
    parts.append('</html>\n')
    return {'catalogo.csv':output.getvalue(),'catalogo.html':'\n'.join(parts)}


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--source',type=Path,required=True);p.add_argument('--write',action='store_true'); a=p.parse_args()
    try:
        rows=catalog(a.source); expected=serialize(a.source,rows)
        for name, content in expected.items():
            target=a.source/'inst/documentation'/name
            if a.write: target.write_bytes(content.encode('utf-8'))
            elif target.read_bytes()!=content.encode('utf-8'): raise ValueError(f'Stale or altered catalog: {name}')
        print(f'PASS: {len(rows)} catalog records; source-only verification');return 0
    except (ValueError,OSError) as e: print('FAIL:',e);return 1
if __name__=='__main__':sys.exit(main())
