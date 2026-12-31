module Main exposing (main)

import Browser
import Html exposing (Html, button, div, h1, main_, nav, p, text)
import Html.Attributes exposing (class)
import Html.Events exposing (onClick)
import Http
import Markdown.Parser
import Markdown.Renderer


type alias Page =
    { slug : String
    , title : String
    }


pages : List Page
pages =
    [ { slug = "getting-started.md", title = "Getting Started" }
    , { slug = "roles-and-teams.md", title = "Roles, Teams & Inheritance" }
    , { slug = "tasks-and-deadlines.md", title = "Tasks, States & Deadlines" }
    , { slug = "cross-linking.md", title = "IDs & #AAAAA-00001 Links" }
    ]


type DocState
    = Loading
    | Loaded String
    | Failed String


type alias Model =
    { current : Page
    , content : DocState
    }


type Msg
    = SelectPage Page
    | GotDoc (Result Http.Error String)


fetchDoc : Page -> Cmd Msg
fetchDoc page =
    Http.get
        { url = "/docs/content/" ++ page.slug
        , expect = Http.expectString GotDoc
        }


init : () -> ( Model, Cmd Msg )
init _ =
    let
        first : Page
        first =
            List.head pages |> Maybe.withDefault { slug = "getting-started.md", title = "Getting Started" }
    in
    ( { current = first, content = Loading }, fetchDoc first )


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        SelectPage page ->
            ( { model | current = page, content = Loading }, fetchDoc page )

        GotDoc (Ok body) ->
            ( { model | content = Loaded body }, Cmd.none )

        GotDoc (Err _) ->
            ( { model | content = Failed "Could not load documentation file." }, Cmd.none )


renderMarkdown : String -> List (Html msg)
renderMarkdown md =
    case Markdown.Parser.parse md of
        Ok blocks ->
            case Markdown.Renderer.render Markdown.Renderer.defaultHtmlRenderer blocks of
                Ok rendered ->
                    rendered

                Err err ->
                    [ p [] [ text ("Render error: " ++ err) ] ]

        Err _ ->
            [ p [] [ text "Markdown parse error." ] ]


view : Model -> Html Msg
view model =
    div [ class "docs-shell" ]
        [ nav []
            (h1 [] [ text "Felarx Docs" ]
                :: List.map
                    (let
                        navButton : Page -> Html Msg
                        navButton =
                            \page ->
                                button
                                    [ class
                                        (if page.slug == model.current.slug then
                                            "active"

                                         else
                                            ""
                                        )
                                    , onClick (SelectPage page)
                                    ]
                                    [ text page.title ]
                     in
                     navButton
                    )
                    pages
            )
        , main_ []
            (case model.content of
                Loading ->
                    [ p [] [ text "Loading..." ] ]

                Failed err ->
                    [ p [] [ text err ] ]

                Loaded md ->
                    renderMarkdown md
            )
        ]


main : Program () Model Msg
main =
    Browser.element
        { init = init
        , update = update
        , subscriptions = \_ -> Sub.none
        , view = view
        }
