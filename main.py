from fastapi import FastAPI, Request
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates

app = FastAPI()
app.mount("/static", StaticFiles(directory="static"), name="static")
templates = Jinja2Templates(directory="templates")

import pandas as pd
import pathlib


@app.get("/", response_class=HTMLResponse)
def root(request: Request):

    df = pd.read_excel(pathlib.Path(__file__).parent.absolute().joinpath("R_version/guides/modern/Grixis.DS.SB.guide.xls"))
    df = df.fillna(0)
    df.iloc[:, 1:df.shape[1]] = df.iloc[:, 1:df.shape[1]].astype(int)

    df = df.iloc[:, :10]

    i = df.index[df.Card == "MD"][0]
    MD = df[:i]
    SB = df[(i+2):]

    counts = df[i:(i+2)]

    return templates.TemplateResponse(
        "index.html",
        {
            "request": request,
            "maindeck": MD.to_html(classes='display compact', table_id='maindeck', index=False),
            "sideboard": SB.to_html(classes='display compact', table_id='sideboard', index=False),
            "counts": counts.to_html(classes='display compact', table_id='counts', index=False)
        },
    )


@app.get("/items/{id}", response_class=HTMLResponse)
def read_item(request: Request, id: str):
    return templates.TemplateResponse("item.html", {"request": request, "id": id})
