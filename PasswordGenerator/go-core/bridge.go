package main

/*
#include <stdlib.h>
*/
import "C"
import (
	"encoding/json"
	"unsafe"

	"github.com/sethvargo/go-password/password"
)

type generateRequest struct {
	Length       int
	NumDigits    int
	NumSymbols   int
	NoUpper      bool
	AllowRepeat  bool
	LowerLetters string
	UpperLetters string
	Digits       string
	Symbols      string
}

type generateResponse struct {
	Password string `json:"password,omitempty"`
	Error    string `json:"error,omitempty"`
}

type defaultsResponse struct {
	LowerLetters string `json:"lowerLetters"`
	UpperLetters string `json:"upperLetters"`
	Digits       string `json:"digits"`
	Symbols      string `json:"symbols"`
}

func generatePassword(req generateRequest) generateResponse {
	if req.Length <= 0 {
		return generateResponse{Error: "password length must be greater than zero"}
	}

	gen, err := password.NewGenerator(&password.GeneratorInput{
		LowerLetters: req.LowerLetters,
		UpperLetters: req.UpperLetters,
		Digits:       req.Digits,
		Symbols:      req.Symbols,
	})
	if err != nil {
		return generateResponse{Error: err.Error()}
	}

	res, err := gen.Generate(req.Length, req.NumDigits, req.NumSymbols, req.NoUpper, req.AllowRepeat)
	if err != nil {
		return generateResponse{Error: err.Error()}
	}

	return generateResponse{Password: res}
}

func marshalCString(v any) *C.char {
	data, err := json.Marshal(v)
	if err != nil {
		fallback, _ := json.Marshal(generateResponse{Error: err.Error()})
		return C.CString(string(fallback))
	}
	return C.CString(string(data))
}

func goStringOrEmpty(ptr *C.char) string {
	if ptr == nil {
		return ""
	}
	return C.GoString(ptr)
}

//export GoPasswordGenerate
func GoPasswordGenerate(
	length C.int,
	numDigits C.int,
	numSymbols C.int,
	noUpper C.int,
	allowRepeat C.int,
	lowerLetters *C.char,
	upperLetters *C.char,
	digits *C.char,
	symbols *C.char,
) *C.char {
	req := generateRequest{
		Length:       int(length),
		NumDigits:    int(numDigits),
		NumSymbols:   int(numSymbols),
		NoUpper:      noUpper != 0,
		AllowRepeat:  allowRepeat != 0,
		LowerLetters: goStringOrEmpty(lowerLetters),
		UpperLetters: goStringOrEmpty(upperLetters),
		Digits:       goStringOrEmpty(digits),
		Symbols:      goStringOrEmpty(symbols),
	}
	return marshalCString(generatePassword(req))
}

//export GoPasswordDefaults
func GoPasswordDefaults() *C.char {
	return marshalCString(defaultsResponse{
		LowerLetters: password.LowerLetters,
		UpperLetters: password.UpperLetters,
		Digits:       password.Digits,
		Symbols:      password.Symbols,
	})
}

//export GoPasswordFree
func GoPasswordFree(ptr *C.char) {
	if ptr != nil {
		C.free(unsafe.Pointer(ptr))
	}
}

func main() {}
