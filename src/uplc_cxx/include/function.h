/* Minimal heap/pipe hierarchy for the standalone Red Alert
   ra_gap_21 repro (repros/uplcxx/ra_gap_21_heap_save_put.cpp), which
   includes "function.h" after the Vanilla-Conquer header of the same
   name.  Shapes mirror redalert/heap.h + common/pipe.h: a virtual
   Put(void const*, int) in the file base, scalar Put overloads in
   PipeClass (base overloads re-exported with a using-declaration),
   and TFixedIHeapClass<T>::Save writing through Pipe&. */
#ifndef UPLCXX_FUNCTION_H
#define UPLCXX_FUNCTION_H

#include <cstddef>
#include <cstdint>

struct FileClass {
    virtual ~FileClass() {}
    virtual void Put(void const* data, int size) { (void)data; (void)size; }
    virtual void Put(char c) { (void)c; }
};

struct PipeClass : public FileClass {
    using FileClass::Put;
    void Put(int32_t v) { (void)v; }
};

typedef PipeClass Pipe;

struct FixedHeapClass {
    int32_t ActiveCount;
    FixedHeapClass() : ActiveCount(0) {}
    virtual ~FixedHeapClass() {}
    virtual int32_t ID(void const* p) const { (void)p; return 1; }
    virtual int32_t Count() const { return ActiveCount; }
};

struct FixedIHeapClass : public FixedHeapClass {
    virtual int32_t Save(Pipe& file) const { (void)file; return 0; }
};

template <class T> struct TFixedIHeapClass : public FixedIHeapClass {
    T* Items[4];
    virtual int32_t Save(Pipe& file) const {
        file.Put(&ActiveCount, sizeof(ActiveCount));
        return 2;
    }
    virtual int32_t ID(T const* p) const { return FixedIHeapClass::ID(p); }
};

#endif /* UPLCXX_FUNCTION_H */
