port module Main exposing (main)

import Json.Encode as Encode
import Process
import Task exposing (Task)
import Time


port report : Encode.Value -> Cmd msg


type alias Cart =
    { price : Int, note : Maybe Int, discount : Int }


type alias Model =
    { count : Int, cart : Cart }


type Msg
    = Tick Time.Posix
    | Never_ Never


init : () -> ( Model, Cmd Msg )
init () =
    ( { count = 0, cart = { price = 5, note = Nothing, discount = 1 } }
    , Task.perform Never_ (loop ())
    )


{-| Never returns: each round asks for the next one.
-}
loop : () -> Task Never Never
loop () =
    Process.sleep 100
        |> Task.andThen
            (\() ->
                let
                    _ =
                        Debug.log "loop" "fields"
                in
                loop ()
            )


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        Tick _ ->
            let
                cart =
                    model.cart

                next =
                    { model
                        | count = model.count + 1
                        , cart =
                            case cart.note of
                                Nothing ->
                                    { cart | note = Just 5 }

                                Just _ ->
                                    cart
                    }
            in
            ( next, report (encode next) )

        Never_ never ->
            Basics.never never


encode : Model -> Encode.Value
encode model =
    Encode.object
        [ ( "word", Encode.string "fields" )
        , ( "count", Encode.int model.count )
        , ( "cart"
          , Encode.object
                [ ( "price", Encode.int model.cart.price )
                , ( "note", Maybe.withDefault Encode.null (Maybe.map Encode.int model.cart.note) )
                , ( "discount", Encode.int model.cart.discount )
                ]
          )
        ]


main : Program () Model Msg
main =
    Platform.worker
        { init = init
        , update = update
        , subscriptions = \_ -> Time.every 100 Tick
        }
